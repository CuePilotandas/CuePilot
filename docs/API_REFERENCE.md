# CuePilot API reference

This document describes the public contract between the Windows agent, the browser dashboard and the iPhone client. The running FastAPI application is the source of truth: use `/openapi.json` or `/docs` to inspect routes currently enabled by the checked-out build.

## Base URL

Local Windows host: `http://127.0.0.1:8765`

From another LAN device, use the Windows host's LAN address, for example `http://<windows-host-ip>:8765`. The host and port are configurable.

API version prefix planned for the full API: `/api/v1`. The current MVP uses the unversioned paths listed below.

All request and response bodies use JSON unless noted otherwise.

## Authentication

### Pair a device

Current MVP: `POST /api/pair`

No bearer token is required. Pairing PIN is configured only on the Windows host.

Request:
```json
{ "pin": "your-private-pairing-pin", "device_name": "CuePilot iPhone" }
```

Current MVP response:
```json
{ "token": "opaque-device-specific-token" }
```

Store the token in the client's secure storage. Do not put it in a URL, query string, log, screenshot or source-controlled file.

### Authenticated requests

Send:
```http
Authorization: Bearer <access_token>
```

A token belongs to one paired device and can be revoked. Never share a token between devices.

## Current MVP endpoint catalogue

| Method | Path | Purpose | Auth |
|---|---|---|---|
| GET | `/api/status` | Agent and system status | None |
| POST | `/api/pair` | Pair a browser/iPhone | Pairing PIN |
| GET | `/api/tracks` | List local tracks | Bearer |
| POST | `/api/tracks` | Add a local path and read tags | Bearer |
| DELETE | `/api/tracks/{track_id}` | Remove a track from CuePilot | Bearer |
| POST | `/api/export/rekordbox` | Create separate Rekordbox XML | Bearer |
| POST | `/api/devices/revoke` | Revoke the current device token | Bearer |

The API currently serves `/docs`, `/redoc` and `/openapi.json`. This running schema is authoritative.

## Local path rules

All file paths supplied to the Windows agent can be absolute or project-relative. Relative paths beginning with `./` are resolved from the repository root, not the terminal's current working directory.

Example media path:
```json
{ "path": "./Music/track.mp3" }
```

Example export path:
```json
{ "destination": "./exports/collection.xml" }
```

The agent converts track paths into absolute file URIs in the Rekordbox XML export. The source audio remains where it is; it is not uploaded.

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
{ "path": "./Music/track.mp3" }
```

### Export Rekordbox XML

`POST /api/export/rekordbox`

Headers: `Authorization: Bearer <token>`

Request:
```json
{ "destination": "./exports/collection.xml" }
```

Response path is returned as the resolved filesystem path:
```json
{ "exported": 1, "path": "<repository-root>/exports/collection.xml" }
```

This is a preliminary exporter. Back up your Rekordbox collection and test with a small sample. Do not overwrite or edit Rekordbox's private database.

## External provider integration contract

The provider adapters and their metadata schema are described in [INTEGRATIONS.md](INTEGRATIONS.md). Spotify and YouTube import endpoints are not enabled in the current MVP API yet; they remain planned until connected to persistence and exposed in the running OpenAPI schema.

## Error responses

FastAPI validation errors use HTTP 422. Application errors generally use 400, 401, 403, 404, 429, 500 or 503. Typical body:
```json
{ "detail": "A human-readable explanation" }
```

Do not expose stack traces, access tokens, provider secrets or local filesystem details in client-facing errors.
