from pathlib import Path
import numpy as np
import librosa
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
        "path": str(file_path), "title": first("title") or file_path.stem,
        "artist": first("artist"), "album": first("album"),
        "duration": duration, "status": "tagged",
    }

def analyze_audio(path: str) -> dict:
    """Analyse a local track. BPM, key and energy are estimates and need review."""
    file_path = project_path(path, must_exist=True)
    if not file_path.is_file():
        raise ValueError("Path is not a file.")
    y, sr = librosa.load(str(file_path), sr=22050, mono=True)
    if y.size < sr * 3:
        raise ValueError("Audio is too short for reliable BPM/key estimation.")
    tempo, _ = librosa.beat.beat_track(y=y, sr=sr)
    tempo_value = float(np.asarray(tempo).reshape(-1)[0])
    chroma = librosa.feature.chroma_stft(y=y, sr=sr)
    mean_chroma = np.mean(chroma, axis=1)
    major = np.array([6.35,2.23,3.48,2.33,4.38,4.09,2.52,5.19,2.39,3.66,2.29,2.88])
    minor = np.array([6.33,2.68,3.52,5.38,2.60,3.53,2.54,4.75,3.98,2.69,3.34,3.17])
    names = ["C","C#","D","D#","E","F","F#","G","G#","A","A#","B"]
    centered = mean_chroma - np.mean(mean_chroma)
    candidates = []
    for mode, profile in (("major", major), ("minor", minor)):
        profile = profile - np.mean(profile)
        for shift, name in enumerate(names):
            candidate = np.roll(profile, shift)
            denom = np.linalg.norm(centered) * np.linalg.norm(candidate)
            corr = float(np.dot(centered, candidate) / denom) if denom else 0.0
            candidates.append((corr, name, mode))
    candidates.sort(reverse=True)
    rms = librosa.feature.rms(y=y)[0]
    energy = float(np.mean(rms))
    return {
        "duration_seconds": float(librosa.get_duration(y=y, sr=sr)),
        "bpm": round(tempo_value, 2) if tempo_value > 0 else None,
        "key": f"{candidates[0][1]} {candidates[0][2]}",
        "key_confidence": round(max(0.0, min(1.0, candidates[0][0])), 3),
        "energy_rms": round(energy, 5),
        "analysis_method": "librosa_heuristic",
    }
