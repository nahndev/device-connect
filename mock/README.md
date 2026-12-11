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

Listens on `http://localhost:8000` (override with `PORT`), Mercure hub on 51338 (`MERCURE_PORT`).
`MOCK_FAST_RETRY=1` shortens the retry delays of failed jobs.

Then run the app against it:

```
flutter run -d windows --dart-define-from-file=config/local.env
```

## API contract (shared by the mock and Leaneo)

Errors are always `{error, message}` (except `/token`, which follows OAuth: `error` is a code such as
`invalid_client` or `DEVICE_REVOKED`). `connectId` and `jobId` are UUIDs made by the server; `printerId` is a SHA-256
(hex) made by the app. Paths are relative to `SERVER_API_URL` (prefix included, e.g.
`https://www.leaneo.com/api/connect`). In the app they are called through `DeviceService`, `PrintJobsService` and
`PrintersService`; topics and events live in `MercureContract`.

| Endpoint | Request | Response |
| --- | --- | --- |
| POST `/pair` | `{code}` or `{authorizationCode, codeVerifier, redirectUri}`, plus `publicKey` (JWK) and `device: {name, windowsVersion, appVersion}` | 201 `{connectId, connectName, customerName, siteName, pairedAt}`. 400/404/409/410 bad code, 429 too many attempts |
| POST `/token` | OAuth 2.0 form: `grant_type=client_credentials`, `client_id=<connectId>`, `client_assertion_type=urn:ietf:params:oauth:client-assertion-type:jwt-bearer`, `client_assertion=<ES256 JWT>` | `{access_token, token_type, expires_in, mercure_token}`. 401 `invalid_client`, or `DEVICE_REVOKED` |
| POST `/unpair` | Bearer | 204 |
| GET `/jobs?status=pending` | Bearer | `{jobs: [{id}]}` |
| GET `/jobs/{jobId}` | Bearer | `{id, documentName, printerId, printerName, fileUrl, sha256, attempt, maxAttempts}` |
| POST `/jobs/{jobId}/status` | Bearer, `{status: printing \| printed \| failed, errorCode?, message?}` | 204; for `failed` 200 `{nextAttemptAt}` (ISO, `null` after the last attempt). 409 once the job is cancelled |
| POST `/jobs/{jobId}/cancel` | Bearer | 204: Leaneo stops retrying the job. 409 `JOB_NOT_CANCELLABLE` while printing or once printed |
| POST `/printers/sync` | Bearer, `{full, printers: [{id, windowsName, status, displayName?, enabled?}]}`; `displayName` / `enabled` only when changed on the Connect | `{printers: [{id, displayName, enabled}]}`; the last change wins |
| Mercure GET SSE on `MERCURE_HUB_URL` | `?topic=/connect/{connectId}`, Bearer `mercure_token`, `Last-Event-ID` | `job.created` `{jobId}`; `printer.config_changed` `{printers: [...]}` or `{command: refresh \| testPage, printerId}` |
| Web page `SERVER_CONNECT_PAGE_URL` | `?response_type=code&client_id&redirect_uri&scope&state&code_challenge&code_challenge_method=S256` | Site picker, then redirect to `leaneo-connect:/auth?code&state` (or `?error=access_denied&state`) |

`client_assertion` JWT: header `{alg: ES256, typ: JWT}`; claims `iss` = `sub` = `connectId`, `aud` = the `/token` URL,
`iat`, `exp` (60 s), `jti` (random; the server rejects a reused one). `mercure_token` is signed by Leaneo with the hub
key, claim `mercure.subscribe = ['/connect/<connectId>']`.

The mock checks less than Leaneo must: it does not verify the JWT signature, the `jti` or the hub token's signature.

## Dashboard

`http://localhost:8000/` (`public/index.html`), refreshed every 3 s:

- current pairing code (new code on demand) and the fixed error codes;
- devices with their open Mercure streams; **Thu hồi** revokes one;
- printers of the selected device: rename / enable (pushes `printer.config_changed`), **In thử**, **Yêu cầu app làm
  mới**;
- jobs: create one for a printer (pushes `job.created`), see status, attempt, next retry time and error code, **Huỷ**;
- **Reset mock** clears everything.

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
  2 min, 3 attempts in all (`MOCK_FAST_RETRY=1`: 3 s, 6 s); the answer gives `nextAttemptAt`
- `POST /api/connect/jobs/:jobId/cancel` — the Connect cancels a job (its scheduled retry); 409 while printing or
  once printed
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

- `GET /mock/state` — dump all in-memory devices (with `mercureStreams`, open SSE streams), jobs, printers, tokens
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
- `POST /mock/printers/:printerId/command` — `{ "connectId": "…", "command": "refresh" | "testPage" }`; any
  `printerId` works for `refresh`
- `POST /mock/publish` — publish any Mercure event
  ```json
  { "connectId": "…", "type": "printer.config_changed", "data": { "command": "refresh", "printerId": "…" } }
  ```
- `POST /mock/reset` — clear all state back to empty
