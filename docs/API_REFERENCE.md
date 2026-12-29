# CuePilot API reference

The running FastAPI application is the source of truth. Interactive docs are available at `/docs`, ReDoc at `/redoc`, and the OpenAPI schema at `/openapi.json`.

## Base URL and paths

Default local base URL: `http://127.0.0.1:8765`. For another device on the same LAN, use `http://<windows-host-ip>:8765`.

The current MVP uses the unversioned paths below. The planned `/api/v1` prefix has not been applied to this build.

All bodies are JSON. Protected endpoints require `Authorization: Bearer <device-token>`.

## Pairing

### `POST /api/pair`

Request:
```json
{ "pin": "configured-private-pin", "device_name": "CuePilot iPhone" }
```
Response:
```json
{ "token": "opaque-device-specific-token", "token_type": "bearer" }
```
The pairing PIN and provider credentials live only on the Windows host. Treat the returned token as a password.

## Live MVP routes

| Method | Path | Auth | Description |
|---|---|---|---|
| GET | `/api/status` | No | Agent, CPU, RAM, active job count and uptime |
| POST | `/api/pair` | Pairing PIN | Create a device token |
| GET | `/api/tracks` | Bearer | List local tracks and analysis fields |
| POST | `/api/tracks` | Bearer | Add/read tags from a local file path |
| DELETE | `/api/tracks/{track_id}` | Bearer | Remove the track record from CuePilot; does not delete the audio file |
| POST | `/api/tracks/{track_id}/analyze` | Bearer | Queue audio analysis; returns HTTP 202 |
| GET | `/api/jobs` | Bearer | List the latest jobs |
| GET | `/api/jobs/{job_id}` | Bearer | Get job state and error |
| POST | `/api/import/spotify` | Bearer | Import one Spotify track or a Spotify playlist's metadata |
| POST | `/api/import/youtube` | Bearer | Import metadata from one YouTube video; no playlists |
| GET | `/api/imports` | Bearer | List import runs |
| GET | `/api/imports/{import_id}/items` | Bearer | List metadata items |
| POST | `/api/imports/{import_id}/match` | Bearer | Match imported metadata to local tracks |
| POST | `/api/export/rekordbox` | Bearer | Export all or selected track records to XML |
| POST | `/api/devices/revoke` | Bearer | Revoke the current device token |

## Path handling

A local file or export destination can be absolute or relative. Relative paths beginning with `./` are resolved from the repository root, independent of the process working directory.

Add-track request:
```json
{ "path": "./Music/track.mp3" }
```

Export request:
```json
{ "destination": "./exports/collection.xml" }
```

Selected-track export:
```json
{ "destination": "./exports/selected.xml", "track_ids": [2, 5, 8] }
```

## Analysis

### `POST /api/tracks/{track_id}/analyze`

Returns:
```json
{ "job_id": 12, "track_id": 42, "status": "queued" }
```

Analysis runs on the Windows host using librosa. It estimates BPM, key and RMS energy. These are heuristic estimates, not guaranteed DJ-grade readings. Track status becomes `analysing`, then `analysed` or `failed`. Job status is `queued`, `running`, `completed` or `failed`.

## Music-link metadata import

### `POST /api/import/spotify`

Accepts either a single track or playlist URL/URI:
```json
{ "url": "https://open.spotify.com/track/TRACK_ID" }
```
or
```json
{ "url": "https://open.spotify.com/playlist/PLAYLIST_ID" }
```

Requires `SPOTIFY_CLIENT_ID` and `SPOTIFY_CLIENT_SECRET` on the Windows host for public metadata via Client Credentials. An optional user access token can be passed in `X-Spotify-Access-Token`; the current iOS and web clients do not yet implement Spotify user sign-in, so private playlists are not available through the app-token flow. Spotify content is metadata only: downloading or stream-ripping Spotify content is not supported.

### `POST /api/import/youtube`

Accepts one video URL:
```json
{ "url": "https://www.youtube.com/watch?v=VIDEO_ID" }
```

Uses `yt-dlp` for metadata extraction in no-download, no-playlist mode. No YouTube Data API key is needed. Playlist-only URLs are rejected. This endpoint does not download audio or video.

Both import endpoints return:
```json
{ "import_id": 3, "provider": "youtube", "title": "Video title", "item_count": 1 }
```

The client can then call `POST /api/imports/{import_id}/match`. Matches are suggestions based on normalized title/artist similarity and must be reviewed by the user.

## Rekordbox export

The endpoint writes a separate XML file to the requested destination. The current XML output is an early collection-only implementation; it does not yet write hot cues, memory cues or loops and has not been certified against all Rekordbox versions. Back up the Rekordbox collection and test a small batch before importing. CuePilot never writes to Rekordbox's internal database.

## Errors

Typical status codes: 400 invalid input/path; 401 missing or revoked device token or expired Spotify user token; 403 wrong pairing PIN or provider access denied; 404 missing track/import/job; 429 provider rate limit; 503 missing provider configuration; 500 unexpected server error. Error bodies use `{ "detail": "message" }`.

Do not surface tracebacks, secrets or raw authorization values to clients.
