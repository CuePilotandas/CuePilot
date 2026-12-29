# Development guide

## Windows agent

Requirements: Windows 10/11 and Python 3.11. Use `py -3.11` to select the intended Python interpreter.

From the repository root:

```powershell
Copy-Item .env.example .env
notepad .env
cd windows-agent
py -3.11 -m venv .venv
.\.venv\Scripts\Activate.ps1
py -3.11 -m pip install --upgrade pip
py -3.11 -m pip install -r requirements.txt
py -3.11 -m cuepilot.desktop
```

The desktop launcher starts the API and opens links to the dashboard and OpenAPI docs. For terminal-only development, use `py -3.11 -m cuepilot`.

## API documentation

With the agent running:
- Swagger UI: `http://127.0.0.1:8765/docs`
- ReDoc: `http://127.0.0.1:8765/redoc`
- OpenAPI JSON: `http://127.0.0.1:8765/openapi.json`

Use the generated schema to confirm the endpoints in your checkout.

## Web client

The static client in `web/` is served by FastAPI. It should call only the CuePilot agent. Provider secrets must never appear in `web/app.js` or any browser-delivered file.

## iOS client

The SwiftUI sources are in `ios/CuePilot`. Project generation uses XcodeGen and `ios/project.yml`. Build/signing requires Xcode on macOS or a compatible hosted macOS build service. The repository does not include signing credentials or a prebuilt IPA.

## Tests

From `windows-agent` with the virtual environment activated:

```powershell
py -3.11 -m unittest discover -s tests -v
```

## Adding an API endpoint

1. Add request/response models with Pydantic.
2. Add the route under the appropriate `/api/v1` router.
3. Protect user/library operations with device authentication.
4. Validate path, size, pagination and external input.
5. Return typed errors with useful messages.
6. Add tests for success, validation, unauthorized access and failure cases.
7. Verify the generated `/openapi.json` and update `API_REFERENCE.md`.

## Provider adapters

Provider modules belong under `windows-agent/cuepilot/providers/`. They must normalize third-party data into CuePilot-owned models and never return provider credentials to clients. Respect provider pagination, rate limits, retry guidance, privacy and usage policies.
