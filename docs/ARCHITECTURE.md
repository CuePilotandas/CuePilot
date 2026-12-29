# Architecture

## Runtime topology

The Windows host runs the Python 3.11 agent, FastAPI service, SQLite database, local audio analysis workers and PySide6 desktop launcher. The browser dashboard and SwiftUI iPhone app are clients. The clients send requests to the Windows host; they do not hold Spotify or Google API credentials and do not receive music files from provider APIs.

## Runtime modules

- `api.py`: FastAPI endpoints, authentication and background job orchestration.
- `config.py`: root-relative paths, environment variables and provider credentials.
- `db.py`: SQLite connection and schema creation.
- `analyzer.py`: Mutagen metadata reader and librosa BPM/key/energy estimation.
- `providers/spotify.py`: Spotify Web API playlist metadata adapter.
- `providers/youtube.py`: YouTube Data API v3 playlist/video metadata adapter.
- `matching.py`: normalized title/artist similarity matching.
- `rekordbox.py`: preliminary XML collection writer.
- `desktop.py`: PySide6 agent launcher and local resource display.
- `web/`: browser client.
- `ios/CuePilot/`: native iPhone controller source.

## Data flow

1. A device pairs with the Windows agent and receives its own bearer token.
2. A user adds a local audio path, written as `./Music/example.mp3` or an absolute path.
3. The Windows host reads tags and stores a track row in SQLite.
4. A playlist URL can be imported through Spotify or YouTube metadata APIs.
5. Imported metadata is normalized and saved separately from local track records.
6. CuePilot suggests possible local matches using title and artist similarity. The suggestions require user review.
7. User can queue an audio-analysis job for a local file.
8. The analysis worker estimates BPM, key and RMS energy and persists the result.
9. User exports all or selected local tracks into a separate Rekordbox XML file.
10. User imports the XML through Rekordbox's own supported interface.

## Storage

SQLite stores local track paths, tags, analysis results, job state, paired-device tokens and imported provider metadata. Audio files stay in their existing locations. Relative paths beginning with `./` are anchored to the repository root so launching from a different shell directory does not silently change their meaning.

## Provider boundaries

Spotify and YouTube credentials are loaded only by the Windows process from the root `.env`. Provider modules return normalized metadata objects. No stream downloading or audio extraction is implemented. Provider API quotas, scopes, attribution and policies apply.

## Networking and security

The service defaults to localhost. A trusted-LAN test may bind to `0.0.0.0` after a private pairing PIN is configured. This MVP still lacks pairing rate limiting, robust device administration and a hardened HTTPS gateway; do not expose it directly to the internet. Remote use is not implemented.
