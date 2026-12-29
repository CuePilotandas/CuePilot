# CuePilot

CuePilot is a local-first DJ music preparation project. The Windows PC hosts the agent and local data; the browser dashboard and SwiftUI iPhone app are controllers. Rekordbox integration is through separate XML export files only.

> **Current status: MVP scaffold.** The repository now includes a runnable Windows API/desktop launcher, SQLite data store, browser dashboard, SwiftUI source and basic Rekordbox XML export. The advanced audio analysis, playlist integrations, cue detection and secure remote gateway are not implemented yet. See [implementation status](docs/IMPLEMENTATION_STATUS.md).

## Included components

- `windows-agent/`: Python 3.11 FastAPI service, SQLite persistence, Mutagen tag reader, PySide6 desktop launcher and XML exporter.
- `web/`: browser dashboard served by the Windows agent.
- `ios/`: SwiftUI iPhone controller source and XcodeGen project specification.
- `data/`: runtime SQLite database location (user music is not stored in Git).
- `docs/`: product specification, architecture, Rekordbox and security notes.

## Windows setup

Install Python 3.11, then in PowerShell:

```powershell
cd D:\CuePilot
Copy-Item .env.example .env
notepad .env
```

Set a private `CUEPILOT_PAIR_PIN`. For LAN testing, set `CUEPILOT_HOST=0.0.0.0`; keep the service on a trusted network. Then:

```powershell
cd D:\CuePilot\windows-agent
py -3.11 -m venv .venv
.\.venv\Scripts\Activate.ps1
py -3.11 -m pip install -r requirements.txt
py -3.11 -m cuepilot.desktop
```

The desktop window opens the web dashboard at `http://127.0.0.1:8765/`; API docs are at `/docs`. Enter a local Windows audio file path in the web dashboard, then pair first using the PIN configured in the root `.env`.

## iPhone setup

The SwiftUI source is in `ios/CuePilot`. On macOS with Xcode and XcodeGen installed, run `xcodegen generate` from `ios/`, open the generated `CuePilot.xcodeproj`, select your signing team and build. This repository does not include a signed IPA. OpenFruit Windows builds are experimental and not guaranteed.

## Safety and compatibility

- The agent defaults to localhost. Only bind to the LAN after setting a private pairing PIN.
- **Do not port-forward this prototype or expose it to the internet.** It does not yet include a hardened HTTPS gateway, PIN throttling or full device administration.
- Rekordbox XML output is an initial compatibility scaffold. Back up your collection and test with a small sample. It does not yet export cue/loop data.
- Playlist URL support is currently a planned feature; this MVP does not download audio.
- Never commit music files, database contents, signing credentials or tokens.

See [docs/IMPLEMENTATION_STATUS.md](docs/IMPLEMENTATION_STATUS.md) for what works and what remains.
