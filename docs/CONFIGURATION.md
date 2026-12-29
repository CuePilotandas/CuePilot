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
| `YOUTUBE_API_KEY` | Optional | Empty | Google API key for YouTube Data API v3. |
| `ANALYSIS_WORKERS` | Future | `1` | Maximum concurrent analysis tasks; adaptive scheduling is not yet complete. |
| `LOG_LEVEL` | No | `INFO` | Logging verbosity. |

## Example

```dotenv
CUEPILOT_HOST=127.0.0.1
CUEPILOT_PORT=8765
CUEPILOT_PAIR_PIN=replace-this-with-a-private-pin
CUEPILOT_DATA_DIR=./data
SPOTIFY_CLIENT_ID=
SPOTIFY_CLIENT_SECRET=
YOUTUBE_API_KEY=
LOG_LEVEL=INFO
```

Do not use the sample PIN. Do not use a real API key in a committed file. If LAN access is enabled, use a trusted network and a strong PIN. The present prototype is not a public-internet service.
