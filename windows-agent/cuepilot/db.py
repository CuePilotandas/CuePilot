import sqlite3
from .config import DB_PATH

def connect():
    db = sqlite3.connect(DB_PATH, check_same_thread=False)
    db.row_factory = sqlite3.Row
    db.execute("PRAGMA foreign_keys=ON")
    return db

def _ensure_column(db, table: str, column: str, declaration: str):
    columns = {row["name"] for row in db.execute(f"PRAGMA table_info({table})")}
    if column not in columns:
        db.execute(f"ALTER TABLE {table} ADD COLUMN {column} {declaration}")

def init_db():
    with connect() as db:
        db.execute("""CREATE TABLE IF NOT EXISTS tracks (
            id INTEGER PRIMARY KEY AUTOINCREMENT, path TEXT UNIQUE NOT NULL,
            title TEXT, artist TEXT, album TEXT, duration REAL, bpm REAL,
            key TEXT, energy REAL, status TEXT NOT NULL DEFAULT 'queued',
            error TEXT, created_at TEXT DEFAULT CURRENT_TIMESTAMP
        )""")
        db.execute("""CREATE TABLE IF NOT EXISTS devices (
            token TEXT PRIMARY KEY, label TEXT NOT NULL,
            created_at TEXT DEFAULT CURRENT_TIMESTAMP
        )""")
        db.execute("""CREATE TABLE IF NOT EXISTS imports (
            id INTEGER PRIMARY KEY AUTOINCREMENT, provider TEXT NOT NULL,
            source_id TEXT, source_url TEXT NOT NULL, title TEXT,
            item_count INTEGER NOT NULL DEFAULT 0,
            created_at TEXT DEFAULT CURRENT_TIMESTAMP
        )""")
        db.execute("""CREATE TABLE IF NOT EXISTS imported_items (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            import_id INTEGER NOT NULL REFERENCES imports(id) ON DELETE CASCADE,
            position INTEGER NOT NULL DEFAULT 0, source_id TEXT, title TEXT,
            artist TEXT, album TEXT, duration_seconds REAL, external_url TEXT,
            isrc TEXT, matched_track_id INTEGER REFERENCES tracks(id) ON DELETE SET NULL,
            match_score REAL
        )""")
        db.execute("""CREATE TABLE IF NOT EXISTS jobs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            track_id INTEGER REFERENCES tracks(id) ON DELETE CASCADE,
            kind TEXT NOT NULL, status TEXT NOT NULL,
            progress REAL NOT NULL DEFAULT 0, stage TEXT,
            error TEXT, created_at TEXT DEFAULT CURRENT_TIMESTAMP,
            updated_at TEXT DEFAULT CURRENT_TIMESTAMP
        )""")
        _ensure_column(db, "tracks", "analysis_json", "TEXT")
