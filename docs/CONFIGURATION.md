# Configuration reference

Copy `.env.example` to `.env` in the repository root. The Windows agent reads this file at startup. Never commit the real `.env`.

| Variable | Required | Default | Description |
|---|---:|---|---|
| `CUEPILOT_HOST` | No | `127.0.0.1` | Bind address. Keep localhost unless LAN access is needed. |
| `CUEPILOT_PORT` | No | `8765` | Agent HTTP port. |
| `CUEPILOT_PAIR_PIN` | Yes for pairing | Empty | Private PIN shared only with devices being paired. |
| `CUEPILOT_DATA_DIR` | No | `./data` | SQLite database and generated runtime data directory. |
| `SPOTIFY_CLIENT_ID` | Optional | Empty | Spotify app client ID. |
| `SPOTIFY_CLIENT_SECRET` | Optional | Empty | Spotify app client secret; Windows host only. |
| `SPOTIFY_REDIRECT_URI` | Optional/future | Empty | Redirect URI for user-consent OAuth/PKCE flow. |
| `ANALYSIS_WORKERS` | Future | `1` | Maximum concurrent analysis tasks; adaptive scheduling is not yet complete. |
| `LOG_LEVEL` | No | `INFO` | Logging verbosity. |

## Provider dependency

`yt-dlp` is installed from `windows-agent/requirements.txt` and is used only for single-YouTube-video metadata extraction. It does not download media or import playlists.

## Example

```dotenv
CUEPILOT_HOST=127.0.0.1
CUEPILOT_PORT=8765
CUEPILOT_PAIR_PIN=replace-this-with-a-private-pin
CUEPILOT_DATA_DIR=./data
SPOTIFY_CLIENT_ID=
SPOTIFY_CLIENT_SECRET=
LOG_LEVEL=INFO
```

Do not use the sample PIN. Do not use a real API secret in a committed file. If LAN access is enabled, use a trusted network and a strong PIN. The present prototype is not a public-internet service.
