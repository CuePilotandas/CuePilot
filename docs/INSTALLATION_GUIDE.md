# CuePilot complete installation and user manual

This guide covers a fresh Windows setup, Python 3.11, the Windows agent, browser dashboard, iPhone source/build, IPA signing and installation concepts, provider API keys, Rekordbox export, backups and troubleshooting.

> **Project status:** CuePilot is an early prototype. Follow [Implementation status](IMPLEMENTATION_STATUS.md) before relying on any feature. Do not expose the current API to the public internet. No ready-to-install IPA is included in this repository.

## 1. What you need

### Windows computer

- Windows 10 or Windows 11, 64-bit.
- Internet access for the first-time Python/package installation.
- Python 3.11 (the Windows Python launcher `py` is recommended).
- Git for Windows.
- Enough free storage for Python packages, your music and analysis data.
- Your music files stored locally on the Windows computer.

### iPhone

- iPhone running iOS 17 or newer.
- Same trusted Wi-Fi/LAN as the Windows computer for local testing.
- A built and correctly signed CuePilot IPA. **This repository currently contains Swift source, not a prebuilt IPA.**

### Optional provider accounts

- Spotify developer app credentials for supported Spotify metadata endpoints.
- Google Cloud project with YouTube Data API v3 enabled for YouTube metadata.
- These are optional. Local file import and analysis do not require provider API keys.

### To compile the native iPhone app

The supported/reliable build route is macOS with Xcode. A Windows-only OpenFruit toolchain is experimental and is not guaranteed to build every Xcode project or SDK. Signing an IPA is a separate step from compiling the app.

## 2. Download the project

Install Git for Windows if it is not already installed. Open PowerShell and run:

```powershell
git --version
git clone https://github.com/ambrusa201/CuePilot.git
Set-Location .\CuePilot
```

The repository is cloned into a folder named `CuePilot` under the current directory. You can clone it anywhere; the project does not require a particular drive or fixed absolute path.

To update an existing checkout later:

```powershell
git pull
```

If you have made local code changes, commit or back them up before pulling.

## 3. Install Python 3.11 on Windows

### Option A — Windows Package Manager

Open PowerShell and run:

```powershell
winget install -e --id Python.Python.3.11
```

Close and reopen PowerShell after installation.

### Option B — Python.org installer

1. Open the official [Python 3.11 Windows documentation](https://docs.python.org/3.11/using/windows.html).
2. Follow its link to the official Python downloads page.
3. Download the **64-bit Windows installer** for Python 3.11.
4. Run the installer. Keep the Python Launcher option enabled. You may enable the option to add Python to PATH as well.
5. Finish installation, then close and reopen PowerShell.

### Verify the installation

Run:

```powershell
py -3.11 --version
py --list
```

The first command should print a Python 3.11 version. If `py` is not recognized, rerun the Python installer and ensure the Python Launcher is installed, then reopen the terminal.

**Important:** use `py -3.11` for CuePilot commands. Do not assume that `python`, `python3` or `python3.11` selects the right installation when several Python versions are installed.

## 4. Configure CuePilot

Run these commands from the repository root (the folder containing `.env.example`):

```powershell
Copy-Item .env.example .env
notepad .env
```

Set a private pairing PIN. Example shape only:

```dotenv
CUEPILOT_HOST=127.0.0.1
CUEPILOT_PORT=8765
CUEPILOT_PAIR_PIN=replace-this-with-your-own-private-pin
CUEPILOT_DATA_DIR=./data
LOG_LEVEL=INFO
SPOTIFY_CLIENT_ID=
SPOTIFY_CLIENT_SECRET=
YOUTUBE_API_KEY=
ANALYSIS_WORKERS=1
```

Do not copy the example PIN as your real PIN. Keep the real `.env` file private; it is excluded from Git. Never paste API secrets or device tokens into issues, screenshots or public messages.

All CuePilot-managed relative paths are based on the repository root. Examples:

- Music file: `./Music/example.mp3`
- XML export: `./exports/collection.xml`
- Runtime database: `./data/cuepilot.sqlite3`

Create the `Music` and `exports` folders yourself if you want to use those examples. The database data folder is created by the application.

## 5. Install the Windows agent

Open PowerShell in the repository root. Run one command at a time:

```powershell
Set-Location .\windows-agent
py -3.11 -m venv .venv
.\.venv\Scripts\Activate.ps1
py -3.11 -m pip install --upgrade pip
py -3.11 -m pip install -r requirements.txt
```

If PowerShell refuses to activate the virtual environment because script execution is restricted, you can skip activation and call the virtual environment's Python directly:

```powershell
.\.venv\Scripts\python.exe -m pip install --upgrade pip
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
```

The virtual environment keeps CuePilot's packages separate from other Python projects. Do not delete `.venv` while CuePilot is running.

### Verify dependencies

With the environment activated:

```powershell
py -3.11 -m pip check
py -3.11 -c "import fastapi, uvicorn, PySide6, psutil, mutagen, librosa, soundfile; print('CuePilot dependencies OK')"
```

If the second command fails, check that the virtual environment is activated. Alternatively use `.\.venv\Scripts\python.exe` instead of `py -3.11`.

## 6. Start CuePilot

From `windows-agent`, with the virtual environment activated:

```powershell
py -3.11 -m cuepilot.desktop
```

A CuePilot desktop window should open. Use its buttons to open:

- Dashboard: [http://127.0.0.1:8765/](http://127.0.0.1:8765/)
- API Swagger documentation: [http://127.0.0.1:8765/docs](http://127.0.0.1:8765/docs)
- OpenAPI schema: [http://127.0.0.1:8765/openapi.json](http://127.0.0.1:8765/openapi.json)
- ReDoc: [http://127.0.0.1:8765/redoc](http://127.0.0.1:8765/redoc)

The dashboard is served by the Windows agent. The root route is not a separate cloud website.

### Stop CuePilot

Close the CuePilot desktop window. If you started the API from a terminal instead, press `Ctrl+C` in that terminal.

## 7. Use the browser dashboard

1. Start the Windows agent.
2. Open `http://127.0.0.1:8765/` on the Windows computer.
3. Enter the pairing PIN from the root `.env` file.
4. Click **Pair**.
5. Add a local audio file using a repository-root-relative path such as `./Music/example.mp3`.
6. Click **Analyse** beside a track to queue its analysis.
7. Refresh the library to see stored metadata and analysis results.
8. To import a playlist's metadata, paste its URL and select Spotify or YouTube. CuePilot will attempt to match the imported metadata against tracks already in your local library.
9. Review the matching results; a match is only a suggestion.
10. Enter a destination such as `./exports/collection.xml` to create a separate Rekordbox XML export.

The audio file is read from the Windows computer. The browser does not upload the music to a server.

## 8. Use CuePilot from an iPhone on the same Wi-Fi

The default configuration binds the agent to `127.0.0.1`, which means only the Windows computer can connect. For a trusted home-LAN test only:

1. Stop CuePilot.
2. Edit the root `.env` file.
3. Change `CUEPILOT_HOST=127.0.0.1` to `CUEPILOT_HOST=0.0.0.0`.
4. Save the file and restart CuePilot.
5. Find the Windows computer's LAN IPv4 address using `ipconfig`. Use the IPv4 address of the active Wi-Fi/Ethernet adapter, not the loopback address.
6. If Windows Firewall prompts you, allow CuePilot/Python on **Private networks only**. Do not enable public-network access.
7. Confirm the iPhone and Windows PC are on the same trusted Wi-Fi/LAN.
8. On the iPhone, open CuePilot and open Settings.
9. Set Agent URL to `http://WINDOWS-LAN-IP:8765`, replacing the example with the actual address.
10. Save the address, enter the pairing PIN and pair.

Example only: `http://192.168.1.25:8765`.

The iOS app needs local-network permission. If iOS asks, allow it. If you previously denied it, review the app's Local Network permission in iOS Settings.

**Security warning:** this prototype uses plain HTTP on the local network and does not yet have a hardened HTTPS gateway or pairing rate limiting. Use it only on a trusted private network. Do not port-forward port 8765, use router DMZ, or expose the agent to the public internet. Remote access is not implemented.

## 9. Spotify API setup (optional)

CuePilot uses Spotify metadata only. It does not download Spotify audio.

1. Create a Spotify developer application using Spotify's official developer portal.
2. Copy the application's Client ID and Client Secret.
3. Put them in the root `.env` file:

```dotenv
SPOTIFY_CLIENT_ID=your_client_id
SPOTIFY_CLIENT_SECRET=your_client_secret
```

4. Save the file and restart the Windows agent.
5. Try importing a playlist URL from the dashboard or iPhone app.

The current adapter uses the Client Credentials flow. It does not log in as a Spotify user and cannot access private user playlists. Spotify may restrict playlist endpoints based on current app eligibility and authorization rules. A failed import may therefore be an API access restriction rather than a CuePilot problem.

Official references: [Spotify Web API](https://developer.spotify.com/documentation/web-api), [Authorization](https://developer.spotify.com/documentation/web-api/concepts/authorization).

## 10. YouTube Data API setup (optional)

CuePilot uses YouTube metadata only. It does not download video or audio.

1. Create or select a project in Google Cloud Console.
2. Enable **YouTube Data API v3** for that project.
3. Create an API key.
4. Restrict the key to YouTube Data API v3 and appropriate application restrictions where possible.
5. Put the key in the root `.env` file:

```dotenv
YOUTUBE_API_KEY=your_google_api_key
```

6. Save and restart CuePilot.
7. Import a public/unlisted playlist or video URL.

The current adapter does not implement Google user OAuth, so it cannot access private playlists. Google API quota limits apply.

Official references: [YouTube Data API](https://developers.google.com/youtube/v3), [playlistItems.list](https://developers.google.com/youtube/v3/docs/playlistItems/list), [quota costs](https://developers.google.com/youtube/v3/determine_quota_cost).

## 11. Build the iPhone app

### What is in this repository

- SwiftUI source: `ios/CuePilot/`
- XcodeGen project definition: `ios/project.yml`
- Minimum deployment target: iOS 17
- Bundle identifier: `com.cuepilot.ios`

There is no prebuilt IPA in the repository.

### Recommended build: macOS + Xcode

On a Mac:

1. Install Xcode from Apple's official distribution channel.
2. Open Xcode once and complete its first-run setup and license prompts.
3. Install XcodeGen using its official installation instructions.
4. Open Terminal and change directory to the repository's `ios` folder.
5. Generate the Xcode project:

```sh
xcodegen generate
```

6. Open `CuePilot.xcodeproj` in Xcode.
7. Select the CuePilot target.
8. Set the signing team and confirm the bundle identifier `com.cuepilot.ios`.
9. Set a connected iPhone or a supported build destination.
10. Build and test the app before distributing it.

For an IPA archive, choose a real-device/archive destination, then use **Product → Archive**. In Xcode Organizer, select the archive and choose **Distribute App**. The distribution method determines the signing and installation route.

### Windows and OpenFruit

OpenFruit is an experimental toolchain, not an official Apple/Xcode replacement. It may fail if the required Apple SDK or compiler components are unavailable, and a successful build is not guaranteed. The current repository does not include an OpenFruit-verified build script or prebuilt IPA. Do not assume that running `openfruit build` on this source tree will work without a generated project and a complete SDK/toolchain.

A hosted macOS build runner is another option if you do not have a Mac, but it still needs valid Apple signing assets and a correctly configured project.

## 12. Sign and install the IPA

**Build, sign and install are three different operations:**

1. **Build:** compile the SwiftUI source into an app/archive.
2. **Sign:** attach a valid Apple signing identity and provisioning profile.
3. **Install:** deliver the signed IPA to a device in a way allowed by its distribution profile.

KSIGN may be used for the signing step if it supports the certificate, provisioning profile, bundle identifier and IPA format you have. It does not compile the Swift source into an IPA. Follow the current KSIGN instructions for its own interface; this guide does not assume undocumented KSIGN buttons or workflows.

### Check the signing requirements

Before signing, confirm:

- The IPA was built for iOS device architecture, not only for the simulator.
- The bundle identifier in the app matches the App ID/profile.
- The signing certificate is valid and matches the provisioning profile.
- For Ad Hoc distribution, the target iPhone is registered in the profile.
- The profile and certificate have not expired or been revoked.
- The app's entitlements are compatible with the profile.

### Common installation/distribution routes

- **TestFlight:** upload a correctly archived build to App Store Connect, then install TestFlight on the iPhone and accept the invitation. TestFlight distribution requires Apple Developer Program access. This is generally the easiest Apple-supported beta-testing experience for invited testers.
- **Ad Hoc:** export an Ad Hoc-signed IPA using a provisioning profile that includes the iPhone's registered device identifier. Install only on devices included in that profile, using an Apple-supported device installation workflow or a compatible signing/distribution tool.
- **Development:** intended for development/testing devices and a development provisioning profile; it is not a general public distribution method.

An IPA file cannot normally be installed on an iPhone by simply opening it in Safari or Files. The signing type and provisioning profile determine which devices can install and run it. If a third-party signing tool is used, verify that the certificate/profile are legitimate and that the tool explains how it installs and refreshes the app. Do not share private signing keys or certificate passwords.

Apple's guides:
- [Distribute apps for beta testing and releases](https://developer.apple.com/documentation/xcode/distributing-your-app-for-beta-testing-and-releases)
- [Distribute to development devices](https://developer.apple.com/documentation/xcode/distributing-apps-to-your-development-devices)

## 13. Import into Rekordbox

1. Finish analysing the local tracks you want to prepare.
2. Export to a new file, for example `./exports/collection.xml`.
3. Open Rekordbox.
4. Back up your Rekordbox library before importing anything.
5. Use Rekordbox's supported XML/library import workflow to import the exported XML.
6. Check a small number of tracks and their file paths before importing a large collection.

CuePilot writes a separate XML file. It does not edit Rekordbox's internal database. The current XML writer is preliminary and does not yet export hot cues, memory cues or loops. Verify compatibility with your Rekordbox version before relying on it.

## 14. Back up and update

### Back up

Stop CuePilot, then copy these items to a safe location:

- Your root `.env` file (keep it private; it contains secrets).
- The `data` folder (contains CuePilot's SQLite database).
- Your own music and export folders, if they are stored inside the repository.
- Any local code changes not pushed to Git.

Do not upload your real `.env`, private signing files or music library to a public repository.

### Update the code

From the repository root:

```powershell
git pull
Set-Location .\windows-agent
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
```

Restart CuePilot after updating. Back up `data` before updating if the database contains information you need.

## 15. Run tests

From `windows-agent` with the virtual environment available:

```powershell
.\.venv\Scripts\python.exe -m unittest discover -s tests -v
```

To inspect dependency health:

```powershell
.\.venv\Scripts\python.exe -m pip check
```

## 16. Troubleshooting

### `py` is not recognized

Re-run the Python 3.11 installer and ensure the Python Launcher is installed. Close and reopen PowerShell. As a fallback, use the full Python executable path shown by the installer.

### `py -3.11` says Python 3.11 is not installed

Run `py --list`. Install Python 3.11, then open a new terminal.

### `Activate.ps1` is blocked

Skip activation and use `.\.venv\Scripts\python.exe` for pip and app commands, as shown above.

### `No module named cuepilot`

Make sure the terminal is in `CuePilot\windows-agent` and that the virtual environment dependencies were installed.

### Port 8765 is already in use

Close the other CuePilot process or change `CUEPILOT_PORT` in the root `.env`, then update the URL in the browser/iPhone app to match.

### Dashboard works on Windows but not iPhone

- Confirm both devices are on the same trusted Wi-Fi.
- Confirm `CUEPILOT_HOST=0.0.0.0` and restart the agent.
- Use the Windows PC's current LAN IPv4 address.
- Check Windows Firewall's Private network rule.
- Check the iPhone's Local Network permission.
- Do not use `127.0.0.1` on the iPhone; that address refers to the iPhone itself.

### Pairing fails

Confirm the root `.env` contains a non-empty `CUEPILOT_PAIR_PIN`, restart the agent after changing it, and enter the same PIN on the client. Never post the PIN or token in a support request.

### Spotify import fails

Check the Client ID and Client Secret, restart the agent, and check whether Spotify currently allows your app to access that playlist endpoint. Private playlists are not supported by the current Client Credentials adapter.

### YouTube import fails

Check that YouTube Data API v3 is enabled, the API key is correct and restricted appropriately, and the project has remaining quota. Private playlists are not supported by the current API-key adapter.

### Analysis fails

Confirm the path points to an existing readable audio file, the format is supported by installed audio libraries, and there is enough free memory/storage. Review the track's error field through the API. BPM/key/energy values are estimates, not guaranteed results.

### iOS app cannot connect

Check the agent URL, same-LAN connectivity, local-network permission and Windows firewall. Plain HTTP is only for local prototype use; the current project does not provide public remote access.

### IPA cannot be installed or opens then closes

The IPA may be simulator-only, incorrectly signed, signed for a different bundle ID, missing the required device in its Ad Hoc profile, or using an expired/revoked certificate/profile. Rebuild and re-sign with matching valid assets. Check the signing tool's error output.

## 17. Current feature limitations

The current MVP does not yet include:

- Spotify user OAuth for private playlists.
- YouTube user OAuth for private playlists.
- Adaptive CPU/RAM/GPU-based analysis scheduling.
- Full job pause/resume/cancel/retry/prioritization.
- Live WebSocket updates.
- Waveform generation and automatic breakdown/drop/vocal-loop cue detection.
- Rekordbox hot cue, memory cue or loop export.
- Hardened HTTPS remote access.
- A signed IPA or a guaranteed Windows-native iOS build pipeline.

See [Implementation status](IMPLEMENTATION_STATUS.md) and [API reference](API_REFERENCE.md) for the exact current API and feature boundaries.


## iPhone connection over a trusted home LAN

The Windows agent intentionally defaults to `127.0.0.1`, which only accepts connections from the Windows PC itself. An iPhone cannot connect to that address. For local-network testing only:

1. Connect the Windows PC and iPhone to the same trusted Wi-Fi/LAN. Avoid guest Wi-Fi; client isolation can block device-to-device traffic.
2. On Windows, open the repository-root `.env` file and set:
   ```dotenv
   CUEPILOT_HOST=0.0.0.0
   CUEPILOT_PORT=8765
   CUEPILOT_PAIR_PIN=replace-this-with-your-own-long-private-pin
   ```
   Keep the PIN private. Do not share it in screenshots or commit your real `.env` file.
3. Add a Windows Firewall rule for private networks only, from an elevated PowerShell window:
   ```powershell
   New-NetFirewallRule -DisplayName "CuePilot local agent" -Direction Inbound -Action Allow -Protocol TCP -LocalPort 8765 -Profile Private
   ```
4. Find the Windows PC's LAN IPv4 address:
   ```powershell
   ipconfig
   ```
   Use the IPv4 address of the active Wi-Fi/Ethernet adapter, not the gateway address and not `127.0.0.1`.
5. Restart CuePilot after changing `.env`. From the iPhone Safari browser, open `http://WINDOWS-PC-IP:8765/api/status`, replacing the placeholder with the PC's LAN IPv4 address. A JSON status response means the network path works.
6. In CuePilot iOS Settings, enter `http://WINDOWS-PC-IP:8765`, save the address, then enter the pairing PIN and pair.

If Safari times out, check that CuePilot is running, both devices are on the same non-guest network, the Windows network profile is Private, the firewall rule exists, and the router/AP does not enable wireless client isolation. Do not configure router port forwarding, DMZ, or public remote access for this prototype. When finished testing on the LAN, you can restore `CUEPILOT_HOST=127.0.0.1` and remove the firewall rule:

```powershell
Remove-NetFirewallRule -DisplayName "CuePilot local agent"
```
