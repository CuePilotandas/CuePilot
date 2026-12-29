# Implementation status

This document distinguishes code present in the repository from product capabilities still planned.

## Implemented in the current repository

- FastAPI Windows agent with Swagger UI and OpenAPI JSON.
- SQLite persistence for local tracks, paired devices, provider imports, imported playlist rows and analysis jobs.
- PIN pairing and bearer-token authorization for protected endpoints.
- Relative project paths beginning with `./`, resolved from the repository root.
- Local audio metadata reading using Mutagen.
- Local BPM, musical-key and RMS-energy estimation jobs using librosa.
- Fixed maximum concurrent analysis tasks configured through `ANALYSIS_WORKERS`.
- Spotify Web API metadata adapter for individual tracks and playlists using server-side Client Credentials for public data; private playlists need user authorization not yet implemented.
- yt-dlp metadata adapter for one YouTube video at a time; no playlist imports and no media downloads.
- Persisted provider imports and title/artist similarity matching to local files.
- Browser dashboard for pairing, adding local tracks, Spotify track/playlist metadata imports, one-video YouTube metadata imports, matching, queueing analysis and XML export.
- SwiftUI client source for status, pairing, metadata import, matching, library and analysis requests.
- iOS device token storage using Keychain.
- PySide6 Windows desktop launcher and CPU/RAM display.
- Preliminary Rekordbox XML collection export for all or selected tracks.
- Unit tests for provider URL parsing, matching and basic XML output.

## Not implemented or not production-ready

- Adaptive concurrency based on live CPU/RAM/disk/GPU load. Current analysis concurrency is fixed by `ANALYSIS_WORKERS`.
- True job pause, resume, cancel, reprioritize and retry operations. Current jobs can be queued and read; failures are persisted.
- Waveform generation, section/drop/breakdown detection, vocal-loop identification and suggested hot/memory cues.
- Spotify user OAuth/PKCE flow for user-specific/private playlists.
- YouTube playlist import and YouTube media downloading are not implemented.
- Advanced duplicate resolution and manual match-review workflow.
- iPhone live WebSocket updates and full queue controls.
- Complete paired-device management UI and pairing rate limiting.
- Hardened HTTPS remote gateway, remote toggle and external security testing.
- Rekordbox cue/loop writing and compatibility testing across Rekordbox versions.
- Signed iOS IPA or generated Xcode project.

## Safe testing

The agent defaults to localhost. To test on a trusted LAN, set `CUEPILOT_HOST=0.0.0.0` and a private `CUEPILOT_PAIR_PIN` in the root `.env`. Do not port-forward this prototype or expose it to the public internet.
