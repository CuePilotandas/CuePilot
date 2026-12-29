import json
import secrets
import threading
import time
import platform
from fastapi import FastAPI, HTTPException, Header, BackgroundTasks
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel, Field
import psutil
from . import __version__
from .config import (PAIR_PIN, WEB_DIR, ANALYSIS_WORKERS, SPOTIFY_CLIENT_ID, SPOTIFY_CLIENT_SECRET)
from .db import connect, init_db
from .analyzer import read_tags, analyze_audio
from .rekordbox import export_xml
from .matching import best_local_match
from .providers.spotify import SpotifyProvider, ProviderError as SpotifyError
from .providers.youtube import YouTubeProvider, YouTubeProviderError

app = FastAPI(title="CuePilot Agent", version=__version__)
init_db()
started = time.time()
analysis_slots = threading.BoundedSemaphore(ANALYSIS_WORKERS)

class PairRequest(BaseModel):
    pin: str
    device_name: str = Field(default="Browser", max_length=80)

class AddTrackRequest(BaseModel):
    path: str

class ExportRequest(BaseModel):
    destination: str
    track_ids: list[int] | None = None

class ImportRequest(BaseModel):
    url: str

def authorized(value: str | None):
    if not value or not value.startswith("Bearer "):
        raise HTTPException(401, "Pair this device first.")
    with connect() as db:
        if not db.execute("SELECT 1 FROM devices WHERE token=?", (value[7:],)).fetchone():
            raise HTTPException(401, "Invalid or revoked device token.")

def save_import(payload: dict) -> dict:
    with connect() as db:
        cursor = db.execute(
            "INSERT INTO imports(provider,source_id,source_url,title,item_count) VALUES(?,?,?,?,?)",
            (payload["provider"], payload.get("source_id"), payload["source_url"],
             payload.get("title"), len(payload.get("items", []))),
        )
        import_id = cursor.lastrowid
        for item in payload.get("items", []):
            db.execute("""INSERT INTO imported_items(
                import_id,position,source_id,title,artist,album,duration_seconds,external_url,isrc
            ) VALUES(?,?,?,?,?,?,?,?,?)""", (
                import_id, item.get("position", 0), item.get("source_id"),
                item.get("title"), item.get("artist"), item.get("album"),
                item.get("duration_seconds"), item.get("external_url"), item.get("isrc"),
            ))
    return {"import_id": import_id, "provider": payload["provider"],
            "title": payload.get("title"), "item_count": len(payload.get("items", []))}

def perform_analysis(job_id: int, track_id: int, path: str):
    with analysis_slots:
        with connect() as db:
            db.execute("UPDATE jobs SET status='running',stage='analysing audio',progress=5,updated_at=CURRENT_TIMESTAMP WHERE id=?", (job_id,))
            db.execute("UPDATE tracks SET status='analysing',error=NULL WHERE id=?", (track_id,))
        try:
            result = analyze_audio(path)
            with connect() as db:
                db.execute("""UPDATE tracks SET bpm=?,key=?,energy=?,duration=?,analysis_json=?,status='analysed',error=NULL WHERE id=?""",
                           (result.get("bpm"), result.get("key"), result.get("energy_rms"),
                            result.get("duration_seconds"), json.dumps(result), track_id))
                db.execute("UPDATE jobs SET status='completed',stage='complete',progress=100,updated_at=CURRENT_TIMESTAMP WHERE id=?", (job_id,))
        except Exception as exc:
            with connect() as db:
                db.execute("UPDATE tracks SET status='failed',error=? WHERE id=?", (str(exc)[:500], track_id))
                db.execute("UPDATE jobs SET status='failed',stage='failed',error=?,updated_at=CURRENT_TIMESTAMP WHERE id=?", (str(exc)[:500], job_id))

@app.get("/api/status")
def status():
    vm = psutil.virtual_memory()
    with connect() as db:
        job_count = db.execute("SELECT COUNT(*) FROM jobs WHERE status IN ('queued','running')").fetchone()[0]
    return {"name":"CuePilot","version":__version__,"status":"online",
            "platform":platform.platform(),"cpu_percent":psutil.cpu_percent(),
            "ram_percent":vm.percent,"ram_used_gb":round((vm.total-vm.available)/1024**3,2),
            "job_count":job_count,"uptime_seconds":int(time.time()-started)}

@app.post("/api/pair")
def pair(body: PairRequest):
    if not PAIR_PIN or PAIR_PIN == "replace-with-a-long-private-pin":
        raise HTTPException(503, "Set CUEPILOT_PAIR_PIN in the root .env file before pairing.")
    if not secrets.compare_digest(body.pin, PAIR_PIN):
        raise HTTPException(403, "Incorrect pairing PIN.")
    token = secrets.token_urlsafe(32)
    with connect() as db:
        db.execute("INSERT INTO devices(token,label) VALUES(?,?)", (token, body.device_name))
    return {"token": token, "token_type": "bearer"}

@app.get("/api/tracks")
def list_tracks(authorization: str | None = Header(default=None)):
    authorized(authorization)
    with connect() as db:
        return [dict(row) for row in db.execute("SELECT * FROM tracks ORDER BY id DESC")]

@app.post("/api/tracks")
def add_track(body: AddTrackRequest, authorization: str | None = Header(default=None)):
    authorized(authorization)
    try:
        info = read_tags(body.path)
    except Exception as exc:
        raise HTTPException(400, str(exc))
    with connect() as db:
        db.execute("""INSERT INTO tracks(path,title,artist,album,duration,status)
            VALUES(:path,:title,:artist,:album,:duration,:status)
            ON CONFLICT(path) DO UPDATE SET title=excluded.title,artist=excluded.artist,
            album=excluded.album,duration=excluded.duration,status=excluded.status""", info)
        return dict(db.execute("SELECT * FROM tracks WHERE path=?", (info["path"],)).fetchone())

@app.delete("/api/tracks/{track_id}")
def delete_track(track_id: int, authorization: str | None = Header(default=None)):
    authorized(authorization)
    with connect() as db:
        cursor = db.execute("DELETE FROM tracks WHERE id=?", (track_id,))
        if not cursor.rowcount:
            raise HTTPException(404, "Track not found.")
    return {"deleted": track_id}

@app.post("/api/tracks/{track_id}/analyze", status_code=202)
def queue_analysis(track_id: int, background: BackgroundTasks,
                   authorization: str | None = Header(default=None)):
    authorized(authorization)
    with connect() as db:
        row = db.execute("SELECT id,path FROM tracks WHERE id=?", (track_id,)).fetchone()
        if not row:
            raise HTTPException(404, "Track not found.")
        cursor = db.execute("INSERT INTO jobs(track_id,kind,status,stage) VALUES(?,?,'queued','waiting')",
                            (track_id, "audio_analysis"))
        job_id = cursor.lastrowid
    background.add_task(perform_analysis, job_id, track_id, row["path"])
    return {"job_id": job_id, "track_id": track_id, "status": "queued"}

@app.get("/api/jobs")
def list_jobs(authorization: str | None = Header(default=None)):
    authorized(authorization)
    with connect() as db:
        return [dict(row) for row in db.execute("SELECT * FROM jobs ORDER BY id DESC LIMIT 100")]

@app.get("/api/jobs/{job_id}")
def get_job(job_id: int, authorization: str | None = Header(default=None)):
    authorized(authorization)
    with connect() as db:
        row = db.execute("SELECT * FROM jobs WHERE id=?", (job_id,)).fetchone()
    if not row:
        raise HTTPException(404, "Job not found.")
    return dict(row)

@app.post("/api/import/spotify")
def import_spotify(body: ImportRequest, authorization: str | None = Header(default=None),
                   spotify_token: str | None = Header(default=None, alias="X-Spotify-Access-Token")):
    authorized(authorization)
    try:
        result = SpotifyProvider(SPOTIFY_CLIENT_ID, SPOTIFY_CLIENT_SECRET).import_url(body.url, spotify_token or "")
        return save_import(result)
    except (ValueError, SpotifyError) as exc:
        raise HTTPException(getattr(exc, "status_code", 400), str(exc))

@app.post("/api/import/youtube")
def import_youtube(body: ImportRequest, authorization: str | None = Header(default=None)):
    authorized(authorization)
    try:
        result = YouTubeProvider().import_url(body.url)
        return save_import(result)
    except (ValueError, YouTubeProviderError) as exc:
        raise HTTPException(getattr(exc, "status_code", 400), str(exc))

@app.get("/api/imports")
def list_imports(authorization: str | None = Header(default=None)):
    authorized(authorization)
    with connect() as db:
        return [dict(row) for row in db.execute("SELECT * FROM imports ORDER BY id DESC")]

@app.get("/api/imports/{import_id}/items")
def import_items(import_id: int, authorization: str | None = Header(default=None)):
    authorized(authorization)
    with connect() as db:
        if not db.execute("SELECT 1 FROM imports WHERE id=?", (import_id,)).fetchone():
            raise HTTPException(404, "Import not found.")
        return [dict(row) for row in db.execute("SELECT * FROM imported_items WHERE import_id=? ORDER BY position", (import_id,))]

@app.post("/api/imports/{import_id}/match")
def match_import(import_id: int, authorization: str | None = Header(default=None)):
    authorized(authorization)
    with connect() as db:
        if not db.execute("SELECT 1 FROM imports WHERE id=?", (import_id,)).fetchone():
            raise HTTPException(404, "Import not found.")
        items = [dict(row) for row in db.execute("SELECT * FROM imported_items WHERE import_id=? ORDER BY position", (import_id,))]
        tracks = [dict(row) for row in db.execute("SELECT id,title,artist,album,duration,path FROM tracks")]
        results = []
        for item in items:
            track_id, score = best_local_match(item, tracks)
            db.execute("UPDATE imported_items SET matched_track_id=?,match_score=? WHERE id=?", (track_id, score, item["id"]))
            results.append({"item_id":item["id"],"title":item["title"],"artist":item["artist"],
                            "matched_track_id":track_id,"match_score":score,
                            "match_status":"matched" if track_id else "unmatched"})
    return {"import_id":import_id,"matched":sum(1 for r in results if r["matched_track_id"]),"total":len(results),"items":results}

@app.post("/api/export/rekordbox")
def rekordbox_export(body: ExportRequest, authorization: str | None = Header(default=None)):
    authorized(authorization)
    with connect() as db:
        if body.track_ids:
            placeholders = ",".join("?" for _ in body.track_ids)
            rows = [dict(row) for row in db.execute(f"SELECT * FROM tracks WHERE id IN ({placeholders}) ORDER BY id", body.track_ids)]
        else:
            rows = [dict(row) for row in db.execute("SELECT * FROM tracks ORDER BY id")]
    if not rows:
        raise HTTPException(400, "No tracks selected for export.")
    try:
        output = export_xml(rows, body.destination)
    except Exception as exc:
        raise HTTPException(400, str(exc))
    return {"exported":len(rows),"path":output}

@app.post("/api/devices/revoke")
def revoke_current_device(authorization: str | None = Header(default=None)):
    authorized(authorization)
    token = authorization[7:]
    with connect() as db:
        db.execute("DELETE FROM devices WHERE token=?", (token,))
    return {"revoked": True}

if WEB_DIR.exists():
    app.mount("/assets", StaticFiles(directory=WEB_DIR), name="assets")

@app.get("/")
def home():
    index = WEB_DIR / "index.html"
    return FileResponse(index) if index.exists() else {"name":"CuePilot","docs":"/docs"}
