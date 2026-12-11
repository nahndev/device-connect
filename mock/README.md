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

- `POST /api/connect/pair` — pairing code + device registration (spec §4.1)
- `POST /api/connect/token` — issues a bearer access token (mock does not
  verify the JWT signature, only that `connectId` is known)
- `GET /api/connect/jobs/:jobId` — job detail, `fileUrl` points at
  `GET /files/:jobId.pdf` which always serves `files/sample.pdf`
- `POST /api/connect/jobs/:jobId/status` — job status updates
- `POST /api/connect/printers/sync` — printer list sync

Fixed pairing codes exercise error paths without a real server:

| Code          | Response                        |
|---------------|----------------------------------|
| `000000000`   | 429 `RATE_LIMITED`                |
| `111111111`   | 404 `INVALID_PAIRING_CODE`        |
| `222222222`   | 410 `PAIRING_CODE_EXPIRED`        |
| `333333333`   | 409 `PAIRING_CODE_ALREADY_USED`   |
| any other     | 201, pairs a new device           |

## What's missing

There's no Mercure hub here, so real-time job push (`job.created`,
`printer.config_changed`) isn't simulated. Use the `/mock/*` helpers below to
trigger the same effects manually instead of via Mercure.

## Dev-only helpers (`/mock/*`)

Not part of the real API contract — only exist to drive scenarios a real
Mercure push would normally trigger.

- `GET /mock/state` — dump all in-memory devices, jobs, printers, tokens
- `POST /mock/jobs` — create a job for a paired device
  ```json
  { "connectId": "3f2a9c1e-5b7d-4e8a-9c21-7d4e5f6a8b90", "printerId": "printer-1", "printerName": "Mock Printer" }
  ```
  Returns the created job; fetch it via `GET /api/connect/jobs/:id`.
- `POST /mock/devices/:connectId/revoke` — simulate the device being unpaired
- `POST /mock/reset` — clear all state back to empty
