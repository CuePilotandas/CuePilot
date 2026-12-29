from __future__ import annotations
import re
from typing import Any
from urllib.parse import urlparse
import httpx

class ProviderError(RuntimeError):
    def __init__(self, provider: str, message: str, status_code: int = 502):
        super().__init__(message)
        self.provider = provider
        self.status_code = status_code

def spotify_playlist_id(value: str) -> str:
    value = value.strip()
    if value.startswith("spotify:playlist:"):
        playlist_id = value.rsplit(":", 1)[-1]
    else:
        parsed = urlparse(value)
        match = re.search(r"/playlist/([A-Za-z0-9]+)", parsed.path)
        playlist_id = match.group(1) if match else ""
    if not re.fullmatch(r"[A-Za-z0-9]+", playlist_id):
        raise ValueError("This is not a valid Spotify playlist URL or URI.")
    return playlist_id

class SpotifyProvider:
    API_ROOT = "https://api.spotify.com/v1"

    def __init__(self, timeout: float = 20.0):
        self.timeout = timeout

    def import_playlist(self, url: str, access_token: str) -> dict[str, Any]:
        if not access_token or len(access_token) < 20:
            raise ProviderError("spotify", "Connect Spotify in CuePilot first.", 401)
        playlist_id = spotify_playlist_id(url)
        headers = {"Authorization": f"Bearer {access_token}"}
        next_url = f"{self.API_ROOT}/playlists/{playlist_id}/items"
        params: dict[str, Any] | None = {"limit": 100}
        items: list[dict[str, Any]] = []
        try:
            with httpx.Client(timeout=self.timeout, follow_redirects=False) as client:
                while next_url:
                    if not next_url.startswith(self.API_ROOT + "/"):
                        raise ProviderError("spotify", "Spotify returned an unexpected pagination URL.", 502)
                    response = client.get(next_url, headers=headers, params=params)
                    params = None
                    if response.status_code == 401:
                        raise ProviderError("spotify", "Spotify login expired. Reconnect Spotify in CuePilot.", 401)
                    if response.status_code == 429:
                        raise ProviderError("spotify", f"Spotify rate limit reached. Retry after {response.headers.get('Retry-After', 'unknown')} seconds.", 429)
                    if response.status_code == 403:
                        raise ProviderError("spotify", "Spotify denied access. Confirm playlist-read-private was approved and that your Spotify app is eligible for this playlist.", 403)
                    if response.status_code == 404:
                        raise ProviderError("spotify", "Playlist not found or unavailable through Spotify's Web API.", 404)
                    if response.status_code != 200:
                        raise ProviderError("spotify", f"Spotify playlist request returned HTTP {response.status_code}.", 502)
                    payload = response.json()
                    for entry in payload.get("items", []):
                        track = entry.get("item") or entry.get("track") or {}
                        if not track or track.get("type") != "track":
                            continue
                        artists = [artist.get("name", "") for artist in track.get("artists", []) if artist.get("name")]
                        album = track.get("album") or {}
                        external = track.get("external_urls") or {}
                        external_ids = track.get("external_ids") or {}
                        items.append({
                            "source": "spotify", "source_id": track.get("id"),
                            "title": track.get("name"), "artist": ", ".join(artists) or None,
                            "album": album.get("name"),
                            "duration_seconds": (track.get("duration_ms") or 0) / 1000 or None,
                            "isrc": external_ids.get("isrc"),
                            "external_url": external.get("spotify"),
                            "position": len(items),
                        })
                    next_url = payload.get("next")
        except httpx.HTTPError as exc:
            raise ProviderError("spotify", f"Spotify playlist request failed: {exc}") from exc
        return {"provider": "spotify", "source_id": playlist_id, "source_url": url,
                "title": None, "items": items}
