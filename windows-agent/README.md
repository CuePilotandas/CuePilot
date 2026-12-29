# Windows agent

See the [complete installation and user manual](../docs/INSTALLATION_GUIDE.md), especially sections 2–10 and 14–16.

Requirements: Windows 10/11 and Python 3.11. The repository can be cloned into any folder; all CuePilot-managed relative paths are anchored to the repository root.

Quick start from the repository root:

```powershell
Copy-Item .env.example .env
Set-Location .\windows-agent
py -3.11 -m venv .venv
.\.venv\Scripts\Activate.ps1
py -3.11 -m pip install --upgrade pip
py -3.11 -m pip install -r requirements.txt
py -3.11 -m cuepilot.desktop
```

Set a private `CUEPILOT_PAIR_PIN` in the root `.env` before pairing. The agent defaults to localhost. Trusted-LAN testing is possible after configuring `CUEPILOT_HOST=0.0.0.0`, but this prototype must not be port-forwarded or exposed to the public internet.

Examples of repository-root-relative paths: `./Music/track.mp3` and `./exports/collection.xml`.
