import re
from difflib import SequenceMatcher

def normalize(value: str | None) -> str:
    value = (value or "").casefold()
    value = re.sub(r"\([^)]*(?:remix|edit|version|mix)[^)]*\)", " ", value)
    value = re.sub(r"[^a-z0-9]+", " ", value)
    return " ".join(value.split())

def score_match(external: dict, local: dict) -> float:
    title_score = SequenceMatcher(None, normalize(external.get("title")), normalize(local.get("title"))).ratio()
    artist_score = SequenceMatcher(None, normalize(external.get("artist")), normalize(local.get("artist"))).ratio()
    if external.get("artist") and local.get("artist"):
        return round(title_score * 0.72 + artist_score * 0.28, 4)
    return round(title_score, 4)

def best_local_match(external: dict, tracks: list[dict]) -> tuple[int | None, float]:
    best_id, best_score = None, 0.0
    for local in tracks:
        score = score_match(external, local)
        if score > best_score:
            best_id, best_score = local["id"], score
    return (best_id if best_score >= 0.82 else None), best_score
