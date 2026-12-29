# External integrations and API setup

All third-party credentials belong on the Windows agent. Never embed API secrets in the browser JavaScript, the iPhone app, a Git commit or a shared configuration file.

## Spotify Web API

**Purpose:** retrieve playlist and track metadata so CuePilot can match entries to audio files already present in the user's local library.

**Official documentation:**
- Web API overview: https://developer.spotify.com/documentation/web-api
- Authorization concepts: https://developer.spotify.com/documentation/web-api/concepts/authorization
- Client Credentials flow: https://developer.spotify.com/documentation/web-api/concepts/client-credentials-flow
- Get playlist items: https://developer.spotify.com/documentation/web-api/reference/get-playlists-items
- Get track: https://developer.spotify.com/documentation/web-api/reference/get-track

### Credentials

Create an application in the Spotify Developer Dashboard and store the Client ID and Client Secret in the Windows agent's root `.env` file:

```dotenv
SPOTIFY_CLIENT_ID=your_client_id
SPOTIFY_CLIENT_SECRET=your_client_secret
```

For public catalog metadata, use OAuth 2.0 Client Credentials from the Windows backend. This flow authenticates the application and does not grant access to a user's private data. For private or user-specific playlists, implement Authorization Code with PKCE or an appropriate user-consent flow and request only the required scopes. A client secret must never be shipped in a mobile or browser app.

### Metadata flow

1. Parse the Spotify playlist URL or URI and extract its playlist ID.
2. Obtain an app access token on the Windows host.
3. Request `GET https://api.spotify.com/v1/playlists/{playlist_id}/items`.
4. Follow pagination links until all allowed items have been read.
5. Normalize title, artist names, album, duration, Spotify ID, ISRC where supplied and Spotify URL.
6. Save metadata as an import record and match it against local files.
7. Display an attribution link to the corresponding Spotify track or playlist.

### Platform restrictions

Spotify metadata is not an audio file. CuePilot must not stream-rip, download, cache beyond permitted limits or otherwise facilitate downloads of Spotify content. Keep attribution and links to the Spotify service. Do not use Spotify content to train an ML or AI model. Follow the current Spotify Developer Terms and policy notes on the endpoint documentation.

## YouTube Data API v3

**Purpose:** retrieve public video and playlist metadata for track identification and matching against local audio files.

**Official documentation:**
- API overview: https://developers.google.com/youtube/v3
- Search list: https://developers.google.com/youtube/v3/docs/search/list
- Playlist items list: https://developers.google.com/youtube/v3/docs/playlistItems/list
- Videos list: https://developers.google.com/youtube/v3/docs/videos/list
- Quota calculator: https://developers.google.com/youtube/v3/determine_quota_cost
- Developer policies: https://developers.google.com/youtube/terms/developer-policies

### Credentials

Enable YouTube Data API v3 in a Google Cloud project, create an API key and store it only on the Windows host:

```dotenv
YOUTUBE_API_KEY=your_google_api_key
```

Restrict the key to the YouTube Data API and apply suitable application restrictions in Google Cloud Console. Do not put the key in browser code or iOS source.

### Metadata flow

For a playlist URL:
1. Extract the `list` playlist ID.
2. Call `playlistItems.list` with `part=snippet,contentDetails`, `playlistId` and pagination tokens.
3. Collect the video IDs.
4. Call `videos.list` in batches to retrieve duration and available snippet metadata.
5. Normalize title, channel, video ID, duration and canonical YouTube URL.
6. Store metadata and match it against local files.

For a single video URL, call `videos.list` using its video ID. Use `search.list` only for a user-entered search query; it has a separate quota impact and should not be used unnecessarily.

### Quotas and restrictions

Every API request consumes quota. The current YouTube quota model has method-specific buckets and is subject to Google's updates; monitor usage in Google Cloud Console and consult the official quota page rather than hard-coding a quota assumption. Use pagination carefully and avoid repeated searches.

CuePilot only reads metadata. It must not download audio/video, bypass platform controls, extract streams or provide a substitute for an authorized music file.

## Local audio analysis

Audio analysis runs on the Windows PC against local files selected by the user. Planned libraries include Mutagen for tags, librosa/NumPy for signal analysis and SoundFile for audio decoding. Audio contents are not sent to Spotify, YouTube or an external analysis API.

## Apple iOS application

The iPhone app is a SwiftUI client. It uses Foundation `URLSession` to call the Windows agent's REST API. The project includes `NSLocalNetworkUsageDescription` so iOS can explain why CuePilot needs local network access.

Official documentation:
- Local network privacy key: https://developer.apple.com/documentation/bundleresources/information-property-list/nslocalnetworkusagedescription
- URLSession: https://developer.apple.com/documentation/foundation/urlsession

The current client is designed for local-network prototype use. Public remote access requires HTTPS and a hardened gateway; do not use the development HTTP service across the public internet.

## Rekordbox integration

Rekordbox integration is a file workflow, not a public REST API. CuePilot writes a separate XML export for the user to import through Rekordbox. The exporter is an early compatibility implementation. It must be validated against real Rekordbox exports and the target Rekordbox version before cue/loop or playlist compatibility is claimed.

## No embedded third-party secrets

The repository includes only placeholder environment values. Real credentials belong in the root `.env`, which is ignored by Git. Rotate any key that has been accidentally committed or shared.
