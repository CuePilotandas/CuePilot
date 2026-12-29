# Windows agent

Requires Windows 10/11 and Python 3.11.

```powershell
cd D:\CuePilot\windows-agent
py -3.11 -m venv .venv
.\.venv\Scripts\Activate.ps1
py -3.11 -m pip install -r requirements.txt
```

Set `CUEPILOT_PAIR_PIN` in the environment before launching. Start with `py -3.11 -m cuepilot`. Open http://127.0.0.1:8765/ . Keep this prototype on a trusted LAN. Do not port-forward it or expose it to the internet.
