# Implementation status

This document distinguishes code that is currently present from product capabilities that remain planned.

## Implemented in the current repository

- FastAPI Windows agent with interactive OpenAPI/Swagger documentation.
- SQLite persistence for local tracks, paired device tokens, imports, imported playlist rows and analysis jobs.
- PIN pairing and bearer-token authorization for protected endpoints.
- Relative project paths beginning with `./`, resolved from the repository root.
- Local audio metadata reading using Mutagen.
- Local BPM, musical-key and RMS-energy estimation jobs using librosa.
- Environment-configured concurrency cap for analysis background jobs.
- Spotify Web API playlist metadata adapter using server-side Client Credentials.
- YouTube Data API v3 metadata adapter for public/unlisted playlist items and video metadata.
- Persisted playlist imports and title/artist similarity matching to local files.
- Browser dashboard for pairing, adding local tracks, importing playlist metadata, matching, queueing analysis and XML export.
- SwiftUI client source for status, pairing, metadata import, matching, library and analysis requests.
- iOS device token storage using Keychain.
- PySide6 Windows desktop launcher and CPU/RAM display.
- Basic Rekordbox XML collection export for local tracks.

## Not implemented or not production-ready

- Adaptive concurrency based on live CPU/RAM/disk/GPU load. Current analysis concurrency is fixed by `ANALYSIS_WORKERS`.
- Real job pause, resume, cancel, reprioritize and retry operations. Current jobs can be queued and read; failures are persisted.
- Waveform generation, musical section/drop/breakdown detection, vocal-loop identification and suggested hot/memory cues.
- Spotify user OAuth flow for user-specific/private playlists. Client Credentials only works for endpoints/data accessible to an app token; Spotify access is subject to current app and endpoint rules.
- YouTube OAuth for private playlists. Current integration uses an API key for public/unlisted metadata.
- Advanced duplicate resolution and manual match-review workflow.
- iPhone live WebSocket updates and full queue controls.
- Complete paired-device management UI and pairing rate limiting.
- Hardened HTTPS remote gateway, remote toggle and external security testing.
- Rekordbox cue/loop writing and compatibility testing across Rekordbox versions.
- Signed iOS IPA or generated Xcode project.

## Safe testing

The agent defaults to localhost. To test on a trusted LAN, set `CUEPILOT_HOST=0.0.0.0` and a private `CUEPILOT_PAIR_PIN` in the root `.env`. Do not port-forward this prototype or expose it to the public internet.
