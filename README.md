# CuePilot

CuePilot is a local-first DJ music preparation system. The Windows PC runs the agent, stores the library database, reads local music files and performs analysis. A browser dashboard and native iPhone app control that agent. CuePilot creates separate Rekordbox XML exports and never edits Rekordbox's private database.

**Current state:** MVP application foundation with working Windows API, SQLite storage, Spotify track/playlist metadata and single-video YouTube metadata adapters, import persistence, title/artist matching, local BPM/key/energy estimation jobs, browser controls and SwiftUI client source. Advanced cue detection, full queue management, adaptive resource scheduling and secure remote gateway are not complete. See [implementation status](docs/IMPLEMENTATION_STATUS.md).

## Start here

The complete setup and usage manual is **[docs/INSTALLATION_GUIDE.md](docs/INSTALLATION_GUIDE.md)**. It covers:

- Installing Git and Python 3.11 on Windows.
- Cloning the repository and creating the Python virtual environment.
- Installing dependencies and starting the Windows desktop agent.
- Configuring the root `.env` file and provider API credentials.
- Using the browser dashboard and connecting an iPhone on the same LAN.
- Building the SwiftUI app, signing an IPA and understanding iOS installation methods.
- Importing a separate Rekordbox XML file, backups, updates, tests and troubleshooting.

## Features available in this codebase

- Windows desktop launcher built with PySide6.
- FastAPI service with pairing and bearer-token protected endpoints.
- SQLite data store for tracks, imports, imported playlist rows, devices and jobs.
- Local file metadata reader using Mutagen.
- Local audio analysis using librosa: estimated BPM, key and RMS energy.
- Spotify Web API metadata adapter for individual tracks and playlists.
- yt-dlp single-YouTube-video metadata adapter (no playlist imports or media downloads).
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
                │                          ├── yt-dlp metadata extractor
                │                          └── Rekordbox XML writer
                └── local network; remote mode is not included in this MVP
```

## External API integrations

- **Spotify Web API:** server-side OAuth Client Credentials for supported catalog/playlist metadata requests. Spotify account-user authorisation for private playlists is not part of this MVP.
- **YouTube:** yt-dlp reads metadata from one video URL at a time; no YouTube Data API key or playlist support is used.
- **Apple iOS:** native SwiftUI client uses Foundation `URLSession` and the iOS local-network permission.
- **Rekordbox:** separate XML file export/import, no direct database integration.

Credentials are stored only in the Windows agent's root `.env`; never embed provider secrets in web JavaScript or the iPhone app. See [external integrations](docs/INTEGRATIONS.md) for official API documentation and setup.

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
- YouTube media is not downloaded by CuePilot; use only audio files you have permission to use.
- BPM/key/energy results are estimates. Review results before using them in a DJ set.
- Rekordbox XML output is preliminary; back up your collection and test with a small export. Cue/loop export is not implemented.
- Never commit `.env`, provider credentials, access tokens, music files, runtime databases or Apple signing assets.

## Documentation

- [Complete installation and user manual](docs/INSTALLATION_GUIDE.md)
- [Product specification](docs/PRODUCT_SPEC.md)
- [Architecture](docs/ARCHITECTURE.md)
- [API reference](docs/API_REFERENCE.md)
- [External integrations](docs/INTEGRATIONS.md)
- [Configuration](docs/CONFIGURATION.md)
- [Development guide](docs/DEVELOPMENT.md)
- [Rekordbox](docs/REKORDBOX.md)
- [Security](docs/SECURITY.md)
- [Implementation status](docs/IMPLEMENTATION_STATUS.md)
