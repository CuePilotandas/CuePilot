# CuePilot API reference

This document describes the public contract between the Windows agent, the browser dashboard and the iPhone client. The running FastAPI application is the source of truth: use `/openapi.json` or `/docs` to inspect routes currently enabled by the checked-out build.

## Base URL

Local Windows host: `http://127.0.0.1:8765`

From another LAN device, use the Windows host's LAN address, for example `http://192.168.100.21:8765`. The host and port are configurable.

API version prefix: `/api/v1`

All request and response bodies use JSON unless noted otherwise.

## Authentication

### Pair a device

`POST /api/v1/pair`

No bearer token is required. Pairing PIN is configured only on the Windows host.

Request:
```json
{
  "pin": "your-private-pairing-pin",
  "device_name": "CuePilot iPhone"
}
```

Response:
```json
{
  "access_token": "opaque-device-specific-token",
  "token_type": "bearer"
}
```

Store the token in the client's secure storage. Do not put it in a URL, query string, log, screenshot or source-controlled file.

### Authenticated requests

Send:
```http
Authorization: Bearer <access_token>
```

A token belongs to one paired device and can be revoked. Never share a token between devices.

## Endpoint catalogue

The table differentiates the current MVP routes from the full target contract. A route marked **planned** is part of the design but must not be assumed to work until it appears in the running `/openapi.json`.

| Method | Path | Purpose | State |
|---|---|---|---|
| GET | `/api/v1/health` | Process liveness | Planned |
| GET | `/api/v1/status` | Agent and system status | MVP equivalent exists |
| POST | `/api/v1/pair` | Pair a browser/iPhone | MVP equivalent exists |
| GET | `/api/v1/tracks` | List local tracks | MVP equivalent exists |
| POST | `/api/v1/tracks` | Add a local path and read tags | MVP equivalent exists |
| GET | `/api/v1/tracks/{track_id}` | Track detail | Planned |
| DELETE | `/api/v1/tracks/{track_id}` | Remove a track from CuePilot | MVP equivalent exists |
| POST | `/api/v1/tracks/{track_id}/analyze` | Queue analysis | Planned |
| GET | `/api/v1/jobs` | List processing jobs | Planned |
| GET | `/api/v1/jobs/{job_id}` | Job detail | Planned |
| POST | `/api/v1/jobs/{job_id}/pause` | Pause a job | Planned |
| POST | `/api/v1/jobs/{job_id}/resume` | Resume a job | Planned |
| POST | `/api/v1/jobs/{job_id}/cancel` | Cancel a job | Planned |
| POST | `/api/v1/jobs/{job_id}/retry` | Retry a failed job | Planned |
| POST | `/api/v1/import/spotify` | Import Spotify playlist metadata | Planned |
| POST | `/api/v1/import/youtube` | Import YouTube playlist/video metadata | Planned |
| GET | `/api/v1/imports` | List metadata imports | Planned |
| GET | `/api/v1/imports/{import_id}/items` | List imported metadata rows | Planned |
| POST | `/api/v1/imports/{import_id}/match` | Match metadata to local tracks | Planned |
| GET | `/api/v1/devices` | List paired devices | Planned |
| DELETE | `/api/v1/devices/{device_id}` | Revoke a paired device | MVP self-revoke equivalent exists |
| POST | `/api/v1/exports/rekordbox` | Create separate Rekordbox XML | MVP equivalent exists |
| GET | `/api/v1/exports` | List generated exports | Planned |
| GET | `/api/v1/events` | Live event stream | Planned |

## Current MVP endpoint compatibility

Until all versioned routes have shipped, the current prototype exposes these unversioned endpoints:

| Method | Path | Auth |
|---|---|---|
| GET | `/api/status` | Public on the configured host |
| POST | `/api/pair` | Pairing PIN |
| GET | `/api/tracks` | Bearer token |
| POST | `/api/tracks` | Bearer token |
| DELETE | `/api/tracks/{track_id}` | Bearer token |
| POST | `/api/export/rekordbox` | Bearer token |
| POST | `/api/devices/revoke` | Current bearer token |

The current prototype returns a device token in the `token` field from `POST /api/pair`; the versioned target response uses `access_token`. Clients must follow the actual OpenAPI schema for the running version.

## Current endpoint examples

### Read status

`GET /api/status`

Example response:
```json
{
  "name": "CuePilot",
  "version": "0.2.0",
  "status": "online",
  "platform": "Windows",
  "cpu_percent": 12.5,
  "ram_percent": 48.0,
  "ram_used_gb": 7.6,
  "job_count": 0,
  "uptime_seconds": 3600
}
```

### Add a local file

`POST /api/tracks`

Headers: `Authorization: Bearer <token>`

Request:
```json
{
  "path": "D:\\Music\\track.mp3"
}
```

The Windows agent reads tags from that path. The file remains in its existing location; the request does not upload the audio.

### Export Rekordbox XML

`POST /api/export/rekordbox`

Headers: `Authorization: Bearer <token>`

Request:
```json
{
  "destination": "D:\\CuePilot\\exports\\collection.xml"
}
```

Response:
```json
{
  "exported": 1,
  "path": "D:\\CuePilot\\exports\\collection.xml"
}
```

Treat this as a preliminary exporter, back up your collection and test with a small sample. Do not overwrite or edit Rekordbox's private database.

## Standard errors

FastAPI validation errors use HTTP 422. Application errors generally use:
- `400`: invalid file path, unsupported input or invalid request.
- `401`: missing, invalid or revoked device token.
- `403`: incorrect pairing PIN or insufficient permission.
- `404`: requested resource does not exist.
- `429`: provider quota/rate limit or pairing throttling.
- `500`: unexpected agent error.
- `503`: required provider configuration is absent or service unavailable.

Typical error body:
```json
{ "detail": "A human-readable explanation" }
```

Do not expose stack traces, access tokens, provider secrets or local filesystem details in client-facing errors.

## Provider integration routes (target contract)

### Import Spotify playlist metadata

`POST /api/v1/import/spotify`

```json
{ "url": "https://open.spotify.com/playlist/PLAYLIST_ID" }
```

Requires Spotify credentials on the Windows host. Public playlist metadata can use Client Credentials where permitted. Private user playlists require user authorization and the corresponding Spotify scopes. This endpoint imports metadata and Spotify links only; it must never download audio.

### Import YouTube metadata

`POST /api/v1/import/youtube`

```json
{ "url": "https://www.youtube.com/playlist?list=PLAYLIST_ID" }
```

Requires a YouTube Data API v3 key on the Windows host. Public playlist/video metadata only; this endpoint must never download audio or video.

## Events (target)

The future live event stream will publish:
- `status.updated`
- `track.added`
- `track.updated`
- `job.created`
- `job.progress`
- `job.completed`
- `job.failed`
- `export.created`
- `device.revoked`

Each event will contain an event ID, event type, UTC timestamp and a typed data object. Clients must recover from disconnects by calling the REST status and list endpoints.

## OpenAPI

FastAPI automatically serves:
- Swagger UI: `/docs`
- ReDoc: `/redoc`
- OpenAPI JSON: `/openapi.json`

The OpenAPI JSON from the running instance, not this design document, defines the precise live endpoint schema.
