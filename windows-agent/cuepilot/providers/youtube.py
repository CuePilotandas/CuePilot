from __future__ import annotations

import re
from urllib.parse import parse_qs, urlparse
from typing import Any

from yt_dlp import YoutubeDL
from yt_dlp.utils import DownloadError


class YouTubeProviderError(RuntimeError):
    def __init__(self, message: str, status_code: int = 502):
        super().__init__(message)
        self.status_code = status_code


def parse_youtube_video_url(value: str) -> tuple[str, str]:
    """Accept one YouTube video URL and deliberately reject playlist-only URLs."""
    parsed = urlparse(value.strip())
    host = (parsed.hostname or "").lower()
    allowed_hosts = {
        "youtube.com", "www.youtube.com", "m.youtube.com",
        "music.youtube.com", "youtu.be", "www.youtu.be",
    }
    if host not in allowed_hosts:
        raise ValueError("Paste a single YouTube video URL.")

    video_id = (parse_qs(parsed.query).get("v") or [None])[0]
    if host.endswith("youtu.be"):
        video_id = parsed.path.strip("/").split("/")[0] or video_id
    else:
        parts = [part for part in parsed.path.split("/") if part]
        if len(parts) >= 2 and parts[0] in {"shorts", "embed", "live"}:
            video_id = parts[1]

    if not video_id:
        raise ValueError("YouTube playlist links are not supported. Paste one video URL.")
    if not re.fullmatch(r"[A-Za-z0-9_-]{11}", video_id):
        raise ValueError("The YouTube video ID is invalid.")
    return video_id, f"https://www.youtube.com/watch?v={video_id}"


class YouTubeProvider:
    """Read metadata for one video with yt-dlp; never downloads media."""

    def import_url(self, url: str) -> dict[str, Any]:
        video_id, canonical_url = parse_youtube_video_url(url)
        options = {
            "skip_download": True,
            "noplaylist": True,
            "extract_flat": False,
            "quiet": True,
            "no_warnings": True,
            "no_color": True,
            "socket_timeout": 20,
            "ignoreerrors": False,
        }

        try:
            with YoutubeDL(options) as ydl:
                info = ydl.extract_info(canonical_url, download=False)
        except DownloadError as exc:
            raise YouTubeProviderError(
                "yt-dlp could not read this video. It may be private, unavailable, age-restricted, or blocked."
            ) from exc
        except Exception as exc:
            raise YouTubeProviderError(f"YouTube metadata lookup failed: {exc}") from exc

        if not isinstance(info, dict) or info.get("_type") in {"playlist", "multi_video"}:
            raise YouTubeProviderError("Only one YouTube video can be imported at a time.", 400)

        found_id = info.get("id") or video_id
        if found_id != video_id:
            raise YouTubeProviderError("The returned video did not match the submitted URL.")

        item = {
            "source": "youtube",
            "source_id": found_id,
            "title": info.get("title"),
            "artist": info.get("artist") or info.get("uploader") or info.get("channel"),
            "album": info.get("album"),
            "duration_seconds": info.get("duration"),
            "external_url": info.get("webpage_url") or canonical_url,
            "position": 0,
        }
        return {
            "provider": "youtube",
            "source_id": found_id,
            "source_url": canonical_url,
            "title": item.get("title"),
            "items": [item],
        }
