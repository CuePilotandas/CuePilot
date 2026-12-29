from __future__ import annotations

import base64
import re
import threading
import time
from typing import Any
from urllib.parse import urlparse

import httpx


class ProviderError(RuntimeError):
    def __init__(self, provider: str, message: str, status_code: int = 502):
        super().__init__(message)
        self.provider = provider
        self.status_code = status_code


def spotify_resource(value: str) -> tuple[str, str]:
    """Return (resource_type, resource_id) for a Spotify track or playlist link."""
    value = value.strip()
    resource_type = ""
    resource_id = ""

    uri_match = re.fullmatch(r"spotify:(playlist|track):([A-Za-z0-9]+)", value)
    if uri_match:
        resource_type, resource_id = uri_match.groups()
    else:
        parsed = urlparse(value)
        host = (parsed.hostname or "").lower()
        if host not in {"open.spotify.com", "play.spotify.com"}:
            raise ValueError("Paste a Spotify track or playlist URL.")
        parts = [part for part in parsed.path.split("/") if part]
        # Spotify share links may include a locale prefix such as /intl-hu/.
        if parts and re.fullmatch(r"intl-[a-z]{2}", parts[0], re.IGNORECASE):
            parts = parts[1:]
        if len(parts) >= 2 and parts[0] in {"playlist", "track"}:
            resource_type, resource_id = parts[0], parts[1]

    if resource_type not in {"playlist", "track"} or not re.fullmatch(r"[A-Za-z0-9]+", resource_id):
        raise ValueError("This is not a valid Spotify track or playlist URL.")
    return resource_type, resource_id


def spotify_playlist_id(value: str) -> str:
    resource_type, resource_id = spotify_resource(value)
    if resource_type != "playlist":
        raise ValueError("This Spotify link is a track, not a playlist.")
    return resource_id


class SpotifyProvider:
    API_ROOT = "https://api.spotify.com/v1"

    _token_lock = threading.Lock()
    _app_token = ""
    _app_token_expires_at = 0.0

    def __init__(
        self,
        client_id: str = "",
        client_secret: str = "",
        timeout: float = 20.0,
    ):
        self.client_id = client_id
        self.client_secret = client_secret
        self.timeout = timeout

    def _get_app_token(self) -> str:
        if not self.client_id or not self.client_secret:
            raise ProviderError(
                "spotify",
                "Set SPOTIFY_CLIENT_ID and SPOTIFY_CLIENT_SECRET on the Windows agent to import public Spotify metadata.",
                503,
            )

        now = time.monotonic()
        if self.__class__._app_token and now < self.__class__._app_token_expires_at:
            return self.__class__._app_token

        with self.__class__._token_lock:
            now = time.monotonic()
            if self.__class__._app_token and now < self.__class__._app_token_expires_at:
                return self.__class__._app_token

            try:
                with httpx.Client(timeout=self.timeout) as client:
                    response = client.post(
                        "https://accounts.spotify.com/api/token",
                        data={"grant_type": "client_credentials"},
                        auth=(self.client_id, self.client_secret),
                    )
                if response.status_code != 200:
                    raise ProviderError(
                        "spotify",
                        f"Spotify token request failed with HTTP {response.status_code}. Check the app credentials.",
                        502,
                    )
                payload = response.json()
            except httpx.HTTPError as exc:
                raise ProviderError("spotify", f"Spotify token request failed: {exc}") from exc

            token = payload.get("access_token")
            expires_in = int(payload.get("expires_in") or 3600)
            if not token:
                raise ProviderError("spotify", "Spotify did not return an app access token.", 502)

            self.__class__._app_token = token
            self.__class__._app_token_expires_at = time.monotonic() + max(60, expires_in - 60)
            return token

    def _headers(self, access_token: str = "") -> dict[str, str]:
        # A supplied user token can access the user's permitted data. Otherwise,
        # use Client Credentials for public catalog/playlist metadata only.
        token = access_token.strip() if access_token else self._get_app_token()
        if len(token) < 20:
            raise ProviderError("spotify", "Spotify returned an invalid access token.", 401)
        return {"Authorization": f"Bearer {token}"}

    @staticmethod
    def _check_response(response: httpx.Response) -> None:
        if response.status_code == 401:
            raise ProviderError("spotify", "Spotify login expired. Reconnect Spotify in CuePilot.", 401)
        if response.status_code == 429:
            retry_after = response.headers.get("Retry-After", "unknown")
            raise ProviderError("spotify", f"Spotify rate limit reached. Retry after {retry_after} seconds.", 429)
        if response.status_code == 403:
            raise ProviderError(
                "spotify",
                "Spotify denied access. Check the app's Spotify permissions and access eligibility.",
                403,
            )
        if response.status_code == 404:
            raise ProviderError("spotify", "Spotify track or playlist was not found or is unavailable.", 404)
        if response.status_code != 200:
            raise ProviderError("spotify", f"Spotify request returned HTTP {response.status_code}.", 502)

    @staticmethod
    def _normalize_track(track: dict[str, Any], position: int = 0) -> dict[str, Any]:
        artists = [
            artist.get("name", "")
            for artist in track.get("artists", [])
            if artist.get("name")
        ]
        album = track.get("album") or {}
        external = track.get("external_urls") or {}
        external_ids = track.get("external_ids") or {}
        return {
            "source": "spotify",
            "source_id": track.get("id"),
            "title": track.get("name"),
            "artist": ", ".join(artists) or None,
            "album": album.get("name"),
            "duration_seconds": (track.get("duration_ms") or 0) / 1000 or None,
            "isrc": external_ids.get("isrc"),
            "external_url": external.get("spotify"),
            "position": position,
        }

    def import_url(self, url: str, access_token: str) -> dict[str, Any]:
        resource_type, resource_id = spotify_resource(url)
        if resource_type == "track":
            return self.import_track(url, access_token, resource_id)
        return self.import_playlist(url, access_token, resource_id)

    def import_track(
        self, url: str, access_token: str = "", track_id: str | None = None
    ) -> dict[str, Any]:
        if track_id is None:
            resource_type, track_id = spotify_resource(url)
            if resource_type != "track":
                raise ValueError("This Spotify link is a playlist, not a track.")

        headers = self._headers(access_token)
        try:
            with httpx.Client(timeout=self.timeout, follow_redirects=False) as client:
                response = client.get(f"{self.API_ROOT}/tracks/{track_id}", headers=headers)
                self._check_response(response)
                track = response.json()
        except httpx.HTTPError as exc:
            raise ProviderError("spotify", f"Spotify track request failed: {exc}") from exc

        item = self._normalize_track(track)
        return {
            "provider": "spotify",
            "source_id": track_id,
            "source_url": url,
            "title": item.get("title"),
            "items": [item],
        }

    def import_playlist(
        self, url: str, access_token: str = "", playlist_id: str | None = None
    ) -> dict[str, Any]:
        if playlist_id is None:
            playlist_id = spotify_playlist_id(url)

        headers = self._headers(access_token)
        next_url = f"{self.API_ROOT}/playlists/{playlist_id}/items"
        params: dict[str, Any] | None = {"limit": 100}
        items: list[dict[str, Any]] = []

        try:
            with httpx.Client(timeout=self.timeout, follow_redirects=False) as client:
                while next_url:
                    if not next_url.startswith(self.API_ROOT + "/"):
                        raise ProviderError(
                            "spotify", "Spotify returned an unexpected pagination URL.", 502
                        )
                    response = client.get(next_url, headers=headers, params=params)
                    params = None
                    self._check_response(response)
                    payload = response.json()

                    for entry in payload.get("items", []):
                        track = entry.get("item") or entry.get("track") or {}
                        if not track or track.get("type") != "track":
                            continue
                        items.append(self._normalize_track(track, len(items)))

                    next_url = payload.get("next")
        except httpx.HTTPError as exc:
            raise ProviderError("spotify", f"Spotify playlist request failed: {exc}") from exc

        return {
            "provider": "spotify",
            "source_id": playlist_id,
            "source_url": url,
            "title": None,
            "items": items,
        }
