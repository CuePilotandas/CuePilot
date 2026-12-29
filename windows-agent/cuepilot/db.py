import sqlite3
from .config import DB_PATH

def connect():
    db=sqlite3.connect(DB_PATH,check_same_thread=False); db.row_factory=sqlite3.Row; return db

def init_db():
    with connect() as db:
        db.execute('''CREATE TABLE IF NOT EXISTS tracks(id INTEGER PRIMARY KEY AUTOINCREMENT,path TEXT UNIQUE NOT NULL,title TEXT,artist TEXT,album TEXT,duration REAL,bpm REAL,key TEXT,energy REAL,status TEXT NOT NULL DEFAULT 'queued',error TEXT,created_at TEXT DEFAULT CURRENT_TIMESTAMP)''')
        db.execute('''CREATE TABLE IF NOT EXISTS devices(token TEXT PRIMARY KEY,label TEXT NOT NULL,created_at TEXT DEFAULT CURRENT_TIMESTAMP)''')
