# Mock server

Local stand-in for the real PHP/Symfony backend + Mercure hub, used to run the
Flutter app end-to-end on this machine without the server repo. Matches
`config/local.env`. State lives in memory only and resets on restart.

## Run

```
cd mock
pnpm install
pnpm start      # or: pnpm dev (restarts on file change)
```

Listens on `http://localhost:8000` (override with `PORT`).

Then run the app against it:

```
flutter run -d windows --dart-define-from-file=config/local.env
```

## What it implements

- `POST /api/connect/pair` — pairing code, or `{authorizationCode, codeVerifier, redirectUri}` from the browser
  flow (PKCE S256 checked), + device registration (spec §4.1)
- `GET /settings/printing/connect` — browser pairing page (`SERVER_CONNECT_PAGE_URL`): pick a site, **Kết nối**
  redirects to `leaneo-connect:/auth?code&state` (code valid 5 min, single use), **Huỷ** to `?error=access_denied&state`
- `POST /api/connect/token` — issues a bearer access token (mock does not
  verify the JWT signature, only that `connectId` is known)
- `GET /api/connect/jobs?status=pending` — ids of the Connect's pending jobs
- `GET /api/connect/jobs/:jobId` — job detail (`documentName`, `printerId`, `printerName`, `fileUrl`, `sha256`,
  `attempt`, `maxAttempts`); `fileUrl` points at `GET /files/:jobId.pdf` which always serves `files/sample.pdf`
- `POST /api/connect/jobs/:jobId/status` — `{status: printing | printed | failed, errorCode?, message?}`; 409
  `JOB_CANCELLED` once cancelled. `failed` is retried: pending again and `job.created` pushed after 30 s, then
  2 min, 3 attempts in all (`MOCK_FAST_RETRY=1`: 3 s, 6 s)
- `POST /api/connect/printers/sync` — printer list sync: last change wins (`displayName` / `enabled` only sent when
  changed on the Connect), `full` marks missing printers `notFound`, returns `{printers: [{id, displayName, enabled}]}`
- `POST /api/connect/unpair` — the Connect leaves (marks it revoked, closes its Mercure streams)

Fixed pairing codes exercise error paths without a real server:

| Code          | Response                        |
|---------------|----------------------------------|
| `000000000`   | 429 `RATE_LIMITED`                |
| `111111111`   | 404 `INVALID_PAIRING_CODE`        |
| `222222222`   | 410 `PAIRING_CODE_EXPIRED`        |
| `333333333`   | 409 `PAIRING_CODE_ALREADY_USED`   |
| any other     | 201, pairs a new device           |

## Mercure hub

`GET /.well-known/mercure?topic=/connect/<connectId>` on port 51338 (`MERCURE_PORT`, matches
`MERCURE_HUB_URL` in `config/local.env`) and on 8000. Bearer = `mercure_token` from `/token`.

- 401 for an unknown token or a revoked/unpaired device, 403 for another Connect's topic.
- Replays the events after `Last-Event-ID` (last 200 kept in memory), heartbeat comment every 15 s.
- `job.created` is published by `POST /mock/jobs`; any event by `POST /mock/publish`.
- Unpair or revoke closes the device's streams.

## Dev-only helpers (`/mock/*`)

Not part of the real API contract — only exist to drive scenarios a real
Mercure push would normally trigger.

- `GET /mock/state` — dump all in-memory devices, jobs, printers, tokens
- `POST /mock/jobs` — create a job and push `job.created`; without `printerId` it targets the Connect's first
  synced printer
  ```json
  { "connectId": "3f2a9c1e-5b7d-4e8a-9c21-7d4e5f6a8b90", "documentName": "Facture.pdf", "printerId": "…" }
  ```
- `POST /mock/jobs/:jobId/cancel` — cancel a job (status reports then get 409, no more retries)
- `POST /mock/devices/:connectId/revoke` — simulate the device being unpaired in Leaneo (closes its streams)
- `POST /mock/printers/:printerId` — Leaneo changes a printer, then pushes `printer.config_changed`
  ```json
  { "connectId": "…", "displayName": "Accueil", "enabled": false }
  ```
- `POST /mock/printers/:printerId/command` — `{ "connectId": "…", "command": "refresh" | "testPage" }`
- `POST /mock/publish` — publish any Mercure event
  ```json
  { "connectId": "…", "type": "printer.config_changed", "data": { "command": "refresh", "printerId": "…" } }
  ```
- `POST /mock/reset` — clear all state back to empty
