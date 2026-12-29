# Security and networking

## Defaults
- Local/LAN access first.
- Remote access disabled by default.
- Windows agent starts manually.
- Do not expose the prototype API directly to the public internet.

## Pairing and authorization
Pair using a QR code plus PIN. Issue a separate token per device, store tokens securely, allow revocation, and apply role-based permissions and rate limits. Avoid logging PINs, tokens or secrets.

## Remote access
When implemented, use an HTTPS gateway/reverse proxy and forward only its secured port. Do not use router DMZ. Do not forward the internal API port. Provide an obvious remote-access toggle and show its enabled state.

## Secrets
Use environment variables or OS-protected secret storage. Commit only .env.example placeholders. Never commit credentials, signing certificates, provisioning profiles, private keys, tokens, user music or personal library data.

## Release checklist
- Authentication and authorization tests.
- Rate limiting and brute-force protection.
- Token revocation tests.
- HTTPS certificate validation.
- Input/path validation.
- Dependency audit.
- External reachability test before enabling remote access.
