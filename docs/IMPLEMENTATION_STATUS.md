# Implementation status

This first integrated code drop is an **MVP scaffold**, not the full planned product.

## Included now
- FastAPI Windows agent and local status endpoint.
- SQLite persistence for local tracks and paired devices.
- Browser dashboard served by the agent.
- PIN-based pairing and bearer-token authorization for library/export endpoints.
- Read audio metadata tags from local paths using Mutagen.
- Basic Rekordbox XML file generation.
- PySide6 desktop launcher and system resource display.
- SwiftUI iPhone dashboard and pairing/settings source.
- XcodeGen project specification.

## Not implemented yet
- Actual BPM/key/energy audio analysis and adaptive job queue.
- Waveform/section/drop detection and cue/loop suggestions.
- Spotify/YouTube playlist metadata integration and matching engine.
- iPhone add-track, queue management, live WebSocket updates and remote controls.
- Device management UI, PIN attempt throttling and hardened HTTPS remote gateway.
- Verified Rekordbox compatibility for cue/loop data across versions.
- Signed iOS IPA or generated Xcode project.

Do not expose this prototype to the public internet. It defaults to localhost. For trusted LAN testing, set `CUEPILOT_HOST=0.0.0.0` and configure a private pairing PIN in the root `.env`.
