# Windows agent

Requirements: Windows 10/11 and Python 3.11.

Run these commands from the repository root. All project paths are relative; the repository can be cloned into any folder.

```powershell
Copy-Item .env.example .env
Set-Location .\windows-agent
py -3.11 -m venv .venv
.\.venv\Scripts\Activate.ps1
py -3.11 -m pip install -r requirements.txt
py -3.11 -m cuepilot.desktop
```

Set `CUEPILOT_PAIR_PIN` in the root `.env` file before pairing. The agent defaults to localhost. For trusted-LAN access only, change `CUEPILOT_HOST` to `0.0.0.0`. Keep this prototype off the public internet; do not port-forward it.

Local media and export paths may be entered as `./Music/track.mp3` and `./exports/collection.xml`. Relative paths are resolved from the repository root, regardless of the terminal's current directory.
