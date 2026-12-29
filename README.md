# CuePilot

A local-first DJ music preparation system. The Windows PC performs library management and audio analysis; an iPhone app and browser dashboard control it. CuePilot prepares reviewed track analysis for import into Rekordbox using XML, without editing Rekordbox's private database.

> **Status:** product direction and architecture specification. Items described as planned are not yet implemented unless explicitly marked otherwise.

## Agreed product direction

- Windows 11 PC is the processing host; Python 3.11.
- Native SwiftUI iPhone controller plus a browser dashboard.
- LAN and optional remote operation; remote access is off by default and manually enabled.
- Dark purple UI.
- Adaptive analysis scheduling based on CPU/RAM load.
- Playlist URL metadata import for Spotify and YouTube, with matching against local audio files.
- Audio analysis: BPM, key, energy, duration, waveform and structure/section estimates.
- Cue suggestions: first beat, breakdown, first drop, emergency exit/outro, vocal loops and outro loop. Suggestions must be reviewed by the user.
- Rekordbox XML import/export only; never modify its internal database directly.
- Windows startup is manual.
- Device pairing with QR/PIN, per-device tokens and revocation, roles and rate limiting.

## Workflow

1. Add local audio files or import playlist metadata.
2. Match playlist entries to local audio files.
3. Queue tracks for analysis.
4. Analyze tags, BPM, key, energy, waveform and structure.
5. Suggest memory cues and loops for review/editing.
6. Export all completed tracks or selected tracks as a separate Rekordbox XML file.
7. Import that XML using Rekordbox's supported collection import workflow.

## Planned components

| Component | Responsibility |
|---|---|
| Windows agent | Analysis, queue, library, API and system monitoring |
| Windows desktop UI | Start/stop, library, queue, settings and logs |
| Web dashboard | Browser controller for LAN use |
| iPhone app | SwiftUI controller for status, queue, library and controls |
| Analysis engine | BPM, key, energy, waveform and structure estimates |
| Playlist importer | Metadata ingestion and local-file matching |
| Rekordbox exporter | Separate XML export; no direct database writes |

## Monitoring and scheduling

Monitor CPU, RAM, disk activity and GPU where available. Adapt the number of concurrent analysis jobs to system load. Display current track, queue, progress, ETA, logs and errors. Support pause, resume, stop, retry and prioritization.

## Playlist sources and copyright

Spotify and YouTube URLs are for track identification and permitted metadata retrieval. Match entries to local files. Do not bypass DRM, paywalls, platform restrictions or download controls. Downloading audio is only appropriate for files the user owns or is otherwise authorized to download.

## Rekordbox safety

- Use XML import/export, never direct writes to Rekordbox's internal database.
- Support selected-track and full-collection exports.
- Preserve local file paths and supported metadata.
- Detect likely duplicates and validate XML.
- Back up the Rekordbox collection before import.
- Treat BPM/key/cue results as estimates and allow review.
- Test exports on copies and against supported Rekordbox versions.

## Security

- LAN-first; remote access off by default.
- Pair devices with QR code and PIN.
- Per-device tokens, revocation, roles and rate limiting.
- Remote traffic must use HTTPS through a secured gateway.
- Never expose an unauthenticated API directly to the internet.
- No router DMZ. Only forward a secured gateway port after hardening and external testing.
- Keep secrets out of source control and logs.

## Proposed stack

Python 3.11, PySide6, FastAPI, WebSockets, psutil, Mutagen, librosa, NumPy, SQLite, SwiftUI, responsive web dashboard and Rekordbox XML.

## Target repository structure

```text
CuePilot/
├── windows-agent/
│   ├── cuepilot/{api,analyzer,database,importer,monitoring,rekordbox,scheduler}/
│   ├── tests/
│   └── main.py
├── ios/CuePilot/
├── web/
├── docs/
└── data/   # runtime data only; never commit user music or secrets
```

See the docs folder for the product specification, architecture, Rekordbox and security notes.
