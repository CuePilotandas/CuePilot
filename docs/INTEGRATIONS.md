# External integrations and API setup

CuePilot uses provider metadata to identify music and match it against audio files already in the user's local library. It does not download or rip Spotify or YouTube audio.

## Spotify Web API

**Purpose:** import metadata from an individual Spotify track or a Spotify playlist.

Official documentation:
- [Web API overview](https://developer.spotify.com/documentation/web-api)
- [Authorization](https://developer.spotify.com/documentation/web-api/concepts/authorization)
- [Client Credentials flow](https://developer.spotify.com/documentation/web-api/concepts/client-credentials-flow)
- [Get Track](https://developer.spotify.com/documentation/web-api/reference/get-track)
- [Get Playlist Items](https://developer.spotify.com/documentation/web-api/reference/get-playlists-items)

### Setup

Create a Spotify developer application and place its credentials in the root `.env` file:

```dotenv
SPOTIFY_CLIENT_ID=your_client_id
SPOTIFY_CLIENT_SECRET=your_client_secret
```

The client secret stays on the Windows agent. CuePilot uses the Client Credentials flow for public catalog and playlist metadata. A user access token can optionally be sent to the backend in the `X-Spotify-Access-Token` header for data that the user has permission to access. The current iOS and web clients do not yet include a complete Spotify user sign-in flow, so private playlists are not supported through the app-token path.

### Supported links

- Individual track: `https://open.spotify.com/track/TRACK_ID`
- Playlist: `https://open.spotify.com/playlist/PLAYLIST_ID`
- Equivalent `spotify:track:...` and `spotify:playlist:...` URIs

CuePilot fetches metadata, normalizes title, artist, album, duration and source URL, then matches it against the local library. Spotify track and playlist content must remain on Spotify: Spotify's platform policy prohibits facilitating downloads or stream ripping. Retain the source URL and attribution.

## YouTube

**Purpose:** read metadata from one YouTube video at a time, then match it against local audio files.

CuePilot uses the `yt-dlp` Python package for metadata extraction with `skip_download=True` and `noplaylist=True`. A YouTube Data API key is not required.

### Supported links

- A single `youtube.com/watch?v=VIDEO_ID` URL
- A single `youtu.be/VIDEO_ID` URL
- Single Shorts, embed or live-video URLs

YouTube playlist-only URLs are rejected. If a watch URL contains both a video ID and a playlist parameter, CuePilot extracts only the individual video. The adapter does not download audio or video, extract media streams, or process playlists.

## Local audio

Audio analysis runs on the Windows PC against files in the local library. Mutagen reads tags; librosa/NumPy estimate BPM, key and RMS energy. These estimates are heuristic and require review. Audio content is not sent to Spotify or YouTube.

## Apple iOS application

The native iPhone controller is built with SwiftUI and uses Foundation `URLSession` to call the CuePilot REST API. It stores the paired device token in the iOS Keychain. The app includes `NSLocalNetworkUsageDescription`, which Apple requires for apps that access the local network. See [Apple's local network usage description](https://developer.apple.com/documentation/BundleResources/Information-Property-List/NSLocalNetworkUsageDescription) and [URLSession](https://developer.apple.com/documentation/foundation/urlsession).

The current client is for local-network prototype use. Public remote access requires HTTPS and a hardened gateway; do not expose the development HTTP service across the public internet.

## Rekordbox

Rekordbox integration is a file workflow rather than a CuePilot-to-Rekordbox web API. CuePilot writes a separate XML export for the user to import via Rekordbox. This initial writer is not verified for all versions and currently does not export hot cues, memory cues or loops. Back up the library and test a small export.

## Credential hygiene

The repository includes placeholders only. Real credentials belong in the root `.env`, which is ignored by Git. Rotate any key that has been accidentally committed or shared.
