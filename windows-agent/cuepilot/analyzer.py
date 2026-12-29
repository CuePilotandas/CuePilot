from pathlib import Path
from mutagen import File as MutagenFile
from .config import project_path

def read_tags(path: str) -> dict:
    file_path = project_path(path, must_exist=True)
    if not file_path.is_file():
        raise ValueError("Path is not a file.")
    audio = MutagenFile(str(file_path), easy=True)
    tags = audio or {}
    info = getattr(audio, "info", None)
    duration = float(info.length) if info and getattr(info, "length", None) else None

    def first(key):
        value = tags.get(key) if hasattr(tags, "get") else None
        return str(value[0]) if value else None

    return {
        "path": str(file_path),
        "title": first("title") or file_path.stem,
        "artist": first("artist"),
        "album": first("album"),
        "duration": duration,
        "status": "tagged",
    }
