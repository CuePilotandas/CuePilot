from pathlib import Path
import os
from dotenv import load_dotenv

ROOT = Path(__file__).resolve().parents[2]
load_dotenv(ROOT / ".env")

DATA_DIR = Path(os.getenv("CUEPILOT_DATA_DIR", str(ROOT / "data"))).expanduser().resolve()
DATA_DIR.mkdir(parents=True, exist_ok=True)
DB_PATH = DATA_DIR / "cuepilot.sqlite3"
WEB_DIR = ROOT / "web"
PAIR_PIN = os.getenv("CUEPILOT_PAIR_PIN", "")
HOST = os.getenv("CUEPILOT_HOST", "127.0.0.1")
PORT = int(os.getenv("CUEPILOT_PORT", "8765"))
LOG_LEVEL = os.getenv("LOG_LEVEL", "INFO").upper()
SPOTIFY_CLIENT_ID = os.getenv("SPOTIFY_CLIENT_ID", "")
SPOTIFY_CLIENT_SECRET = os.getenv("SPOTIFY_CLIENT_SECRET", "")
YOUTUBE_API_KEY = os.getenv("YOUTUBE_API_KEY", "")
ANALYSIS_WORKERS = max(1, int(os.getenv("ANALYSIS_WORKERS", "1")))
