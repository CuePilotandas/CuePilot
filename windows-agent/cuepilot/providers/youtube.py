from __future__ import annotations
import re
from typing import Any
from urllib.parse import urlparse, parse_qs
import httpx

class YouTubeProviderError(RuntimeError):
    def __init__(self, message: str, status_code: int = 502):
        super().__init__(message)
        self.status_code = status_code

def parse_youtube_url(value: str) -> tuple[str | None, str | None]:
    parsed = urlparse(value.strip())
    host = (parsed.hostname or "").lower()
    query = parse_qs(parsed.query)
    playlist_id = (query.get("list") or [None])[0]
    video_id = (query.get("v") or [None])[0]
    if host in {"youtu.be", "www.youtu.be"}:
        video_id = parsed.path.strip("/").split("/")[0] or video_id
    elif host == "youtube.com" or host.endswith(".youtube.com"):
        parts = [part for part in parsed.path.split("/") if part]
        if len(parts) >= 2 and parts[0] in {"shorts", "embed", "live"}:
            video_id = parts[1]
    else:
        raise ValueError("Enter a YouTube video or playlist URL.")
    if playlist_id and not re.fullmatch(r"[A-Za-z0-9_-]+", playlist_id):
        raise ValueError("Invalid YouTube playlist ID.")
    if video_id and not re.fullmatch(r"[A-Za-z0-9_-]+", video_id):
        raise ValueError("Invalid YouTube video ID.")
    if not playlist_id and not video_id:
        raise ValueError("The URL does not contain a video ID or playlist ID.")
    return playlist_id, video_id

def parse_iso_duration(value: str | None) -> float | None:
    if not value:
        return None
    match = re.fullmatch(r"PT(?:(\d+)H)?(?:(\d+)M)?(?:(\d+(?:\.\d+)?)S)?", value)
    if not match:
        return None
    hours, minutes, seconds = match.groups()
    return int(hours or 0) * 3600 + int(minutes or 0) * 60 + float(seconds or 0)

class YouTubeProvider:
    API_ROOT = "https://youtube.googleapis.com/youtube/v3"

    def __init__(self, api_key: str, timeout: float = 20.0):
        self.api_key = api_key
        self.timeout = timeout

    def _get(self, method: str, params: dict[str, Any]) -> dict[str, Any]:
        if not self.api_key:
            raise YouTubeProviderError("YouTube Data API key is not configured.", 503)
        try:
            response = httpx.get(
                f"{self.API_ROOT}/{method}", params={**params, "key": self.api_key},
                timeout=self.timeout,
            )
        except httpx.HTTPError as exc:
            raise YouTubeProviderError(f"YouTube API request failed: {exc}") from exc
        if response.status_code == 403:
            raise YouTubeProviderError("YouTube API access denied or quota exhausted. Check the Google Cloud project and quota.", 429)
        if response.status_code == 404:
            raise YouTubeProviderError("YouTube playlist or video was not found or is not accessible.", 404)
        if response.status_code != 200:
            raise YouTubeProviderError(f"YouTube API returned HTTP {response.status_code}.", 502)
        payload = response.json()
        if payload.get("error"):
            raise YouTubeProviderError("YouTube API returned an error.")
        return payload

    def import_url(self, url: str) -> dict[str, Any]:
        playlist_id, video_id = parse_youtube_url(url)
        video_ids: list[str] = []
        playlist_title = None
        if playlist_id:
            page_token = None
            while True:
                params: dict[str, Any] = {
                    "part": "snippet,contentDetails", "playlistId": playlist_id, "maxResults": 50
                }
                if page_token:
                    params["pageToken"] = page_token
                page = self._get("playlistItems", params)
                for item in page.get("items", []):
                    details = item.get("contentDetails") or {}
                    snippet = item.get("snippet") or {}
                    found_id = details.get("videoId") or (snippet.get("resourceId") or {}).get("videoId")
                    if found_id:
                        video_ids.append(found_id)
                    if playlist_title is None:
                        playlist_title = snippet.get("title")
                page_token = page.get("nextPageToken")
                if not page_token:
                    break
        elif video_id:
            video_ids = [video_id]

        items: list[dict[str, Any]] = []
        for offset in range(0, len(video_ids), 50):
            ids = video_ids[offset:offset + 50]
            details = self._get("videos", {
                "part": "snippet,contentDetails", "id": ",".join(ids)
            })
            by_id = {video.get("id"): video for video in details.get("items", [])}
            for found_id in ids:
                video = by_id.get(found_id)
                if not video:
                    continue
                snippet = video.get("snippet") or {}
                items.append({
                    "source": "youtube", "source_id": found_id,
                    "title": snippet.get("title"), "artist": snippet.get("channelTitle"),
                    "album": None,
                    "duration_seconds": parse_iso_duration((video.get("contentDetails") or {}).get("duration")),
                    "external_url": f"https://www.youtube.com/watch?v={found_id}",
                    "position": len(items),
                })
        return {"provider": "youtube", "source_id": playlist_id or video_id,
                "source_url": url, "title": playlist_title, "items": items}
