# Architecture

## Runtime topology
Windows 11 host runs the Python 3.11 agent, API, scheduler, analysis workers, SQLite database and desktop UI. Browser and iPhone clients connect over the home LAN. Optional remote access terminates at a hardened HTTPS gateway; the internal API is never exposed directly.

## Proposed modules
- api: FastAPI routes and WebSocket events.
- analyzer: tags, BPM, key, energy, waveform and structure.
- scheduler: adaptive worker concurrency and job priority.
- monitoring: CPU, RAM, disk and supported GPU telemetry.
- importer: playlist metadata parsing and local file matching.
- database: tracks, jobs, cues, devices and settings.
- rekordbox: XML serialization, validation and export.
- desktop: PySide6 host UI.

## Data flow
Import -> match local file -> enqueue -> analyze -> review/edit -> export XML -> import through Rekordbox UI.

## Persistence
SQLite stores track metadata, analysis results, cue suggestions, job state and paired-device records. Audio files remain in their existing locations; do not copy copyrighted music into the repository or upload it to a service by default.

## Networking
Use authenticated API requests and WebSockets. Pair each client, issue revocable device-specific tokens, and enforce role permissions and rate limits. LAN prototype transport may be HTTP only on a trusted network; remote operation requires HTTPS.
