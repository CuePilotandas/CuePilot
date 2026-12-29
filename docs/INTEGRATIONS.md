# External integrations and API setup

Third-party API credentials belong only on the Windows agent. Never embed API secrets in browser JavaScript, the iPhone app, a Git commit or a shared configuration file.

## Spotify Web API

**Purpose:** retrieve playlist item metadata so CuePilot can match entries to local audio files.

Official documentation:
- [Web API overview](https://developer.spotify.com/documentation/web-api)
- [Authorization](https://developer.spotify.com/documentation/web-api/concepts/authorization)
- [Client Credentials flow](https://developer.spotify.com/documentation/web-api/concepts/client-credentials-flow)
- [Get Playlist Items](https://developer.spotify.com/documentation/web-api/reference/get-playlists-items)

The current adapter requests an app access token using Client Credentials and then requests playlist items from the Windows backend. This flow is for public catalog endpoints accessible to an application token. It does not represent a Spotify user and cannot grant access to private user data. Access to a specific playlist endpoint may depend on Spotify's current developer-mode, app eligibility and endpoint authorization rules. A user OAuth/PKCE flow for private playlists is not yet implemented.

### Setup

Create a Spotify developer application and place its values in the root `.env` file:

```dotenv
SPOTIFY_CLIENT_ID=your_client_id
SPOTIFY_CLIENT_SECRET=your_client_secret
```

Never send the client secret to the web or iOS clients. The Windows agent uses it for the token request.

### Metadata flow

1. Parse a Spotify playlist URL or URI and extract the playlist ID.
2. Obtain an app access token on the Windows host.
3. Request `GET https://api.spotify.com/v1/playlists/{playlist_id}/items`.
4. Follow provider pagination URLs.
5. Normalize title, artist names, album, duration, Spotify track ID, ISRC where supplied and the Spotify URL.
6. Save metadata to CuePilot's import tables and match it against the local library.
7. Retain the source URL/attribution link.

Spotify explicitly prohibits downloading Spotify content or facilitating stream ripping. Its content must not be used to train machine-learning or AI models. Follow Spotify's current terms and attribution requirements. See the [Get Playlist Items policy notes](https://developer.spotify.com/documentation/web-api/reference/get-playlists-items).

## YouTube Data API v3

**Purpose:** retrieve public/unlisted playlist and video metadata to identify tracks and match them to local audio files.

Official documentation:
- [YouTube Data API overview](https://developers.google.com/youtube/v3)
- [playlistItems.list](https://developers.google.com/youtube/data/reference/rest/v3/playlistItems/list)
- [videos.list](https://developers.google.com/youtube/data/reference/rest/v3/videos/list)
- [Quota costs](https://developers.google.com/youtube/v3/determine_quota_cost)
- [Developer policies](https://developers.google.com/youtube/terms/developer-policies)

### Setup

Enable YouTube Data API v3 in a Google Cloud project, create an API key, restrict the key to YouTube Data API v3 and keep it in the root `.env`:

```dotenv
YOUTUBE_API_KEY=your_google_api_key
```

The current implementation uses API-key access. It can read public/unlisted metadata accessible to the key. Private playlists require user OAuth and are not supported by this adapter.

### Metadata flow

For a playlist:
1. Parse the `list` query parameter.
2. Call `playlistItems.list` with `part=snippet,contentDetails`, `playlistId` and `maxResults=50`.
3. Follow `nextPageToken` until there are no more pages.
4. Collect video IDs and call `videos.list` in batches of up to 50.
5. Parse ISO-8601 video durations and normalize title, channel, ID and canonical URL.
6. Save metadata to CuePilot and match against local tracks.

For a single video URL, the adapter calls `videos.list` for that video ID. The implementation does not search arbitrary YouTube queries.

### Quota and content restrictions

API calls consume project quota. Costs vary by method and Google can revise quota rules; check Cloud Console and the official quota reference. Do not assume playlist imports are free or unlimited. This adapter does not download video/audio, extract streams, bypass controls or replace a legitimate music file.

## Local audio

Audio analysis runs on the Windows PC against local files. Mutagen reads tags; librosa/NumPy estimate BPM, key and RMS energy. These estimates are heuristic and require review. Audio content is not sent to Spotify or YouTube.

## Apple iOS application

The native iPhone controller is built with SwiftUI and uses Foundation `URLSession` to call the CuePilot REST API. It stores the paired device token in the iOS Keychain. The app includes `NSLocalNetworkUsageDescription`, which Apple requires for apps that access the local network. See [Apple's local network usage description](https://developer.apple.com/documentation/BundleResources/Information-Property-List/NSLocalNetworkUsageDescription) and [URLSession](https://developer.apple.com/documentation/foundation/urlsession).

The current client is for local-network prototype use. Public remote access requires HTTPS and a hardened gateway; do not expose the development HTTP service across the public internet.

## Rekordbox

Rekordbox integration is a file workflow rather than a CuePilot-to-Rekordbox web API. CuePilot writes a separate XML export for the user to import via Rekordbox. This initial writer is not verified for all versions and currently does not export hot cues, memory cues or loops. Back up the library and test a small export.

## Credential hygiene

The repository includes placeholders only. Real credentials belong in the root `.env`, which is ignored by Git. Rotate any key that has been accidentally committed or shared.
