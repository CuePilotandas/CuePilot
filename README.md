# CuePilot

CuePilot is a local-first DJ music preparation system. The Windows PC runs the agent, stores the library database, reads local music files and performs analysis. A browser dashboard and native iPhone app control that agent. CuePilot creates separate Rekordbox XML exports and never edits Rekordbox's private database.

**Current state:** MVP application foundation with working Windows API, SQLite storage, Spotify and YouTube metadata adapters, playlist import persistence, title/artist matching, local BPM/key/energy estimation jobs, browser controls and SwiftUI client source. Advanced cue detection, full queue management, adaptive resource scheduling and secure remote gateway are not complete. See [implementation status](docs/IMPLEMENTATION_STATUS.md).

## Features available in this codebase

- Windows desktop launcher built with PySide6.
- FastAPI service with pairing and bearer-token protected endpoints.
- SQLite data store for tracks, imports, imported playlist rows, devices and jobs.
- Local file metadata reader using Mutagen.
- Local audio analysis using librosa: estimated BPM, key and RMS energy.
- Spotify Web API playlist metadata adapter.
- YouTube Data API v3 playlist/video metadata adapter.
- Title/artist matching from imported metadata to local tracks.
- Browser dashboard for pairing, adding local tracks, metadata imports, analysis and XML export.
- SwiftUI iPhone source for connection, pairing, dashboard and library display.
- Preliminary Rekordbox XML collection export.

## Architecture

```text
iPhone app ─────┐
Browser UI ─────┼── CuePilot REST API ── Windows agent
                │                          ├── SQLite data
                │                          ├── local audio files
                │                          ├── librosa analysis
                │                          ├── Spotify Web API
                │                          ├── YouTube Data API v3
                │                          └── Rekordbox XML writer
                └── local network; remote mode is not included in this MVP
```

## External API integrations

- **Spotify Web API:** server-side OAuth Client Credentials for supported catalog/playlist metadata requests. Spotify account-user authorisation for private playlists is not part of this MVP.
- **YouTube Data API v3:** API-key access for public/unlisted video and playlist metadata.
- **Apple iOS:** native SwiftUI client uses Foundation `URLSession` and the iOS local-network permission.
- **Rekordbox:** separate XML file export/import, no direct database integration.

Credentials are stored only in the Windows agent's root `.env`; never embed provider secrets in web JavaScript or the iPhone app. See [external integrations](docs/INTEGRATIONS.md) for official API documentation and setup.

## Setup

### 1. Configure the repository

Open PowerShell in the cloned repository root:

```powershell
Copy-Item .env.example .env
notepad .env
```

Set `CUEPILOT_PAIR_PIN` to a private value. Add Spotify and YouTube API credentials if you plan to use playlist metadata import. All repository-managed data paths use `./` and resolve from the repository root; the project does not assume a particular drive or clone folder.

### 2. Install and start the Windows agent

From the repository root:

```powershell
Set-Location .\windows-agent
py -3.11 -m venv .venv
.\.venv\Scripts\Activate.ps1
py -3.11 -m pip install --upgrade pip
py -3.11 -m pip install -r requirements.txt
py -3.11 -m cuepilot.desktop
```

Open the dashboard at `http://127.0.0.1:8765/`; interactive API docs are at `http://127.0.0.1:8765/docs`. In the dashboard, pair the browser using the PIN from `.env`.

### 3. Add local audio

Use a path relative to the repository root, such as `./Music/track.mp3`. CuePilot reads metadata and analyses the local file; it does not upload the audio.

### 4. iPhone application

The SwiftUI source is in `ios/CuePilot`, and `ios/project.yml` defines the XcodeGen project. On macOS with Xcode and XcodeGen installed, generate the project from the `ios` folder, open it in Xcode, configure signing and build. This repository does not contain a signed IPA or signing credentials.

## API documentation

- [REST API reference](docs/API_REFERENCE.md)
- [Provider setup and official API references](docs/INTEGRATIONS.md)
- [Configuration](docs/CONFIGURATION.md)
- Live OpenAPI schema: `/openapi.json`
- Swagger UI: `/docs`
- ReDoc: `/redoc`

The current implementation uses unversioned `/api/...` routes. The documented `/api/v1` prefix is a future versioning target, not a live route prefix.

## Important limits

- The development server defaults to localhost. Do not expose it directly to the public internet or port-forward it.
- LAN access is for trusted-network testing only. A hardened HTTPS gateway, pairing rate limiting and full device administration are required before any remote-access release.
- Spotify and YouTube integrations read metadata only. CuePilot does not rip or download streaming audio or video.
- Spotify's policies require appropriate attribution and prohibit stream ripping and using Spotify content to train AI/ML models.
- YouTube API use is subject to Google's quota and developer policies.
- BPM/key/energy results are estimates. Review results before using them in a DJ set.
- Rekordbox XML output is preliminary; back up your collection and test with a small export. Cue/loop export is not implemented.
- Never commit `.env`, provider credentials, access tokens, music files, runtime databases or Apple signing assets.

## Documentation

- [Product specification](docs/PRODUCT_SPEC.md)
- [Architecture](docs/ARCHITECTURE.md)
- [API reference](docs/API_REFERENCE.md)
- [External integrations](docs/INTEGRATIONS.md)
- [Configuration](docs/CONFIGURATION.md)
- [Development guide](docs/DEVELOPMENT.md)
- [Rekordbox](docs/REKORDBOX.md)
- [Security](docs/SECURITY.md)
- [Implementation status](docs/IMPLEMENTATION_STATUS.md)
