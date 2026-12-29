import secrets,time,platform
from fastapi import FastAPI,HTTPException,Header
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel
import psutil
from . import __version__
from .config import PAIR_PIN,WEB_DIR
from .db import connect,init_db
from .analyzer import read_tags
from .rekordbox import export_xml
app=FastAPI(title="CuePilot Agent",version=__version__); init_db(); started=time.time()
class Pair(BaseModel): pin:str; device_name:str="Browser"
class AddTrack(BaseModel): path:str
class Export(BaseModel): destination:str
def auth(value):
    if not value or not value.startswith("Bearer "): raise HTTPException(401,"Pair this device first")
    with connect() as db:
        if not db.execute("SELECT 1 FROM devices WHERE token=?",(value[7:],)).fetchone(): raise HTTPException(401,"Invalid or revoked token")
@app.get("/api/status")
def status():
    vm=psutil.virtual_memory()
    return {"name":"CuePilot","version":__version__,"status":"online","platform":platform.platform(),"cpu_percent":psutil.cpu_percent(),"ram_percent":vm.percent,"ram_used_gb":round((vm.total-vm.available)/1024**3,2),"job_count":0,"uptime_seconds":int(time.time()-started)}
@app.post("/api/pair")
def pair(body:Pair):
    if not PAIR_PIN or PAIR_PIN=="replace-with-a-private-pin": raise HTTPException(503,"Set CUEPILOT_PAIR_PIN before pairing")
    if not secrets.compare_digest(body.pin,PAIR_PIN): raise HTTPException(403,"Incorrect pairing PIN")
    token=secrets.token_urlsafe(32)
    with connect() as db: db.execute("INSERT INTO devices(token,label) VALUES(?,?)",(token,body.device_name[:80]))
    return {"token":token}
@app.get("/api/tracks")
def tracks(authorization:str|None=Header(default=None)):
    auth(authorization)
    with connect() as db: return [dict(r) for r in db.execute("SELECT * FROM tracks ORDER BY id DESC")]
@app.post("/api/tracks")
def add_track(body:AddTrack,authorization:str|None=Header(default=None)):
    auth(authorization)
    try: info=read_tags(body.path)
    except Exception as e: raise HTTPException(400,str(e))
    with connect() as db:
        db.execute("INSERT INTO tracks(path,title,artist,album,duration,status) VALUES(:path,:title,:artist,:album,:duration,:status) ON CONFLICT(path) DO UPDATE SET title=excluded.title,artist=excluded.artist,album=excluded.album,duration=excluded.duration,status=excluded.status",info)
        return dict(db.execute("SELECT * FROM tracks WHERE path=?",(info["path"],)).fetchone())
@app.delete("/api/tracks/{track_id}")
def delete_track(track_id:int,authorization:str|None=Header(default=None)):
    auth(authorization)
    with connect() as db:
        cur=db.execute("DELETE FROM tracks WHERE id=?",(track_id,))
        if not cur.rowcount: raise HTTPException(404,"Track not found")
    return {"deleted":track_id}
@app.post("/api/export/rekordbox")
def export(body:Export,authorization:str|None=Header(default=None)):
    auth(authorization)
    with connect() as db: rows=[dict(r) for r in db.execute("SELECT * FROM tracks ORDER BY id")]
    if not rows: raise HTTPException(400,"No tracks to export")
    try: path=export_xml(rows,body.destination)
    except Exception as e: raise HTTPException(400,str(e))
    return {"exported":len(rows),"path":path}
@app.post("/api/devices/revoke")
def revoke(authorization:str|None=Header(default=None)):
    auth(authorization)
    with connect() as db: db.execute("DELETE FROM devices WHERE token=?",(authorization[7:],))
    return {"revoked":True}
if WEB_DIR.exists(): app.mount("/assets",StaticFiles(directory=WEB_DIR),name="assets")
@app.get("/")
def home():
    index=WEB_DIR/"index.html"
    return FileResponse(index) if index.exists() else {"name":"CuePilot","docs":"/docs"}
