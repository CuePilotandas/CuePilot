from __future__ import annotations
import base64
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
    TOKEN_URL = "https://accounts.spotify.com/api/token"
    API_ROOT = "https://api.spotify.com/v1"

    def __init__(self, client_id: str, client_secret: str, timeout: float = 20.0):
        self.client_id = client_id
        self.client_secret = client_secret
        self.timeout = timeout
        self._token: str | None = None

    def _access_token(self) -> str:
        if not self.client_id or not self.client_secret:
            raise ProviderError("spotify", "Spotify API credentials are not configured.", 503)
        credentials = base64.b64encode(f"{self.client_id}:{self.client_secret}".encode()).decode()
        try:
            response = httpx.post(
                self.TOKEN_URL,
                data={"grant_type": "client_credentials"},
                headers={"Authorization": f"Basic {credentials}"},
                timeout=self.timeout,
            )
        except httpx.HTTPError as exc:
            raise ProviderError("spotify", f"Spotify token request failed: {exc}") from exc
        if response.status_code != 200:
            raise ProviderError("spotify", f"Spotify token endpoint returned HTTP {response.status_code}.", 502)
        self._token = response.json()["access_token"]
        return self._token

    def import_playlist(self, url: str) -> dict[str, Any]:
        playlist_id = spotify_playlist_id(url)
        token = self._access_token()
        headers = {"Authorization": f"Bearer {token}"}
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
                        headers = {"Authorization": f"Bearer {self._access_token()}"}
                        response = client.get(next_url, headers=headers)
                    if response.status_code == 429:
                        retry_after = response.headers.get("Retry-After", "unknown")
                        raise ProviderError("spotify", f"Spotify rate limit reached. Retry after {retry_after} seconds.", 429)
                    if response.status_code == 403:
                        raise ProviderError("spotify", "Spotify denied this playlist request. Check app eligibility, endpoint access and user authorization requirements.", 403)
                    if response.status_code == 404:
                        raise ProviderError("spotify", "Spotify playlist was not found or is not accessible through the Web API.", 404)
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
