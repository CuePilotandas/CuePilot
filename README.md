# CuePilot

CuePilot is a local-first DJ music preparation and library management system. A Windows PC runs the processing agent and stores the library database. A browser dashboard and a native iPhone app control that agent. CuePilot analyses audio files that the user already has locally and creates separate Rekordbox XML export files for review and import.

**Project state:** working MVP foundation with a documented API contract. The source tree includes the Windows FastAPI service, PySide6 launcher, SQLite storage, browser client, SwiftUI client source and initial Rekordbox XML writer. Some planned capabilities are still marked as planned in [IMPLEMENTATION_STATUS.md](docs/IMPLEMENTATION_STATUS.md); do not assume every endpoint described as planned is already live.

## What CuePilot is designed to do

- Maintain a local library of audio files and their metadata.
- Import playlist metadata from supported provider APIs and match it to local audio files.
- Analyse local files for BPM, musical key, energy and duration.
- Eventually estimate waveforms, track sections, drops, breakdowns and cue/loop suggestions.
- Run a work queue with progress, errors, retry and adaptive concurrency.
- Show Windows CPU, memory, disk and supported GPU telemetry.
- Control the Windows agent from the desktop app, browser dashboard or paired iPhone.
- Export a separate Rekordbox XML file; never write directly to Rekordbox's internal database.
- Support LAN use first. Secure remote access is a separate, disabled-by-default deployment feature.

## Components

| Directory | Purpose |
|---|---|
| `windows-agent/cuepilot/` | FastAPI application, configuration, database and analysis/provider modules |
| `windows-agent/tests/` | Automated tests |
| `web/` | Browser dashboard served by the Windows agent |
| `ios/CuePilot/` | SwiftUI iPhone controller source |
| `ios/project.yml` | XcodeGen project definition |
| `docs/` | Product, architecture, API, integrations, setup and security documentation |
| `data/` | Runtime database and generated exports; user data is not committed |

## Architecture

```text
iPhone (SwiftUI) ─────┐
Browser dashboard ───┼── HTTP/JSON API ── Windows agent
                     │                       ├── SQLite
                     │                       ├── local audio files
                     │                       ├── analysis workers
                     │                       ├── Spotify metadata API
                     │                       ├── YouTube Data API
                     │                       └── Rekordbox XML exporter
                     └── LAN first; secured HTTPS gateway for future remote use
```

The Windows agent is authoritative for library paths, analysis, queue state and exports. The iPhone and web clients are controllers, not separate copies of the music library.

## APIs and external services

- **CuePilot REST API:** FastAPI JSON endpoints; interactive OpenAPI docs are served at `/docs` and the machine-readable contract at `/openapi.json`.
- **Spotify Web API:** playlist and track metadata only. Public catalog access uses OAuth 2.0 Client Credentials on the Windows host. User-private playlist access requires a user-consent OAuth flow and the appropriate scopes.
- **YouTube Data API v3:** public video/playlist metadata only, using a Google API key held by the Windows agent.
- **Apple APIs:** the iPhone app uses SwiftUI and Foundation `URLSession` to call the CuePilot API over the local network.
- **Rekordbox:** XML file import/export, not a direct database API.
- **Audio analysis:** local processing of files selected by the user; no third-party audio upload is required.

See [API_REFERENCE.md](docs/API_REFERENCE.md), [INTEGRATIONS.md](docs/INTEGRATIONS.md) and [CONFIGURATION.md](docs/CONFIGURATION.md).

## Windows 11 setup

Use Python 3.11. Open PowerShell in the repository root:

```powershell
Copy-Item .env.example .env
notepad .env
```

Set a long, private `CUEPILOT_PAIR_PIN`. Add provider credentials only when enabling those integrations. For local-only use, leave `CUEPILOT_HOST=127.0.0.1`. For trusted-LAN access, set `CUEPILOT_HOST=0.0.0.0` and use a private network.

Then install and launch:

```powershell
cd windows-agent
py -3.11 -m venv .venv
.\.venv\Scripts\Activate.ps1
py -3.11 -m pip install --upgrade pip
py -3.11 -m pip install -r requirements.txt
py -3.11 -m cuepilot.desktop
```

Open the dashboard at `http://127.0.0.1:8765/`. API documentation is at `http://127.0.0.1:8765/docs`.

## iPhone app

The SwiftUI source is in `ios/CuePilot`. The project definition is `ios/project.yml`. On macOS with Xcode and XcodeGen installed, run `xcodegen generate` from the `ios` folder, open the generated project in Xcode, configure the signing team and build. The repository does not contain a signed IPA. Experimental Windows toolchains are not a guaranteed substitute for Xcode.

The app needs local-network permission to reach the Windows host. The permission description is configured in the iOS project definition.

## Development and API contract

- All JSON endpoints are versioned under `/api/v1`.
- Send `Authorization: Bearer <device_token>` to protected endpoints.
- Pairing is performed once per device; the returned token is specific to that device.
- API errors use a JSON `detail` field and standard HTTP status codes.
- Provider secrets remain on the Windows host and are never placed in the web bundle or iOS app.
- Use the interactive OpenAPI schema to check the running build's actual routes.

Full request/response definitions and provider requirements are in the docs folder.

## Safety, privacy and limitations

- The development server is for localhost or a trusted LAN only. **Do not port-forward it or expose it directly to the internet.**
- Remote access requires a separately hardened HTTPS gateway, stronger pairing protection, rate limiting, device administration and security testing. It is not enabled by this MVP.
- Spotify and YouTube integrations read metadata only. CuePilot does not download or rip streams, bypass DRM, or circumvent provider restrictions.
- Track analysis runs on local files. The app does not upload audio to Spotify, YouTube or an external analysis service.
- Rekordbox XML support is an initial compatibility layer. Back up the Rekordbox collection and test a small export before importing. Cue/loop export is not considered verified until tested against the target Rekordbox version.
- Never commit `.env`, tokens, API keys, signing certificates, provisioning profiles, private keys, a personal music library or the runtime database.

## Documentation

- [Product specification](docs/PRODUCT_SPEC.md)
- [Architecture](docs/ARCHITECTURE.md)
- [REST API reference](docs/API_REFERENCE.md)
- [External integrations and API keys](docs/INTEGRATIONS.md)
- [Configuration reference](docs/CONFIGURATION.md)
- [Development guide](docs/DEVELOPMENT.md)
- [Rekordbox integration](docs/REKORDBOX.md)
- [Security and networking](docs/SECURITY.md)
- [Implementation status](docs/IMPLEMENTATION_STATUS.md)
