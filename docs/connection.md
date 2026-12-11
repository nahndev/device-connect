# Connection

`lib/features/connection`: keeps Connect online, drives the tray icon (spec A3, A7, §4.2).

| `ConnectionStatus` | Tray | Meaning |
| --- | --- | --- |
| `unpaired` | Red | Shows `PairingPage` |
| `connected` | Green | Ready to print |
| `reconnecting` | Orange | Connection lost |
| `failed` | Red | Needs action (revoked, wrong server, proxy) |

Tray menu: Open, Reconnect, Quit.

## Mercure

- One SSE subscription to `MERCURE_HUB_URL` with the `mercure_token` returned by `/token`; outbound only, no polling.
- Topic and events from `MercureContract`: `/connect/{connectId}`, `job.created`, `printer.config_changed`.
- Reconnect with exponential backoff (max 60 s), send `Last-Event-ID`, then fetch pending jobs and reconcile printers.
- Token expired → sign a new JWT; refused (revoked) → `failed` and back to pairing.
- Starts with Windows (MSIX startup task).

## Current state

- `MercureClient` (`lib/core/network/mercure/`): own Dio on `MERCURE_HUB_URL`, `Accept: text/event-stream`, Bearer `mercure_token`, `Last-Event-ID`; `SseParser` turns lines into `MercureEvent`. No byte for 90 s (heartbeats included) = dead connection; the hub heartbeat must be shorter. 401/403 → `ErrorCode.unauthorized`.
- `ConnectionRepositoryImpl`: one loop per start; `reconnecting` → `connected`, then on error or hub close `reconnecting` (or `failed` for `proxyBlocked` / `invalidServerUrl`) with backoff 1 s, 2 s, 4 s… max 60 s, reset once connected. `unauthorized` renews the `mercure_token`. Streams: `changes`, `events`, `connected` (after each (re)connection, for missed jobs and printer settings).
- Revoked (`DEVICE_REVOKED` from `/token` or any API call via `TokenProvider.revocations`): loop stops, credentials and key deleted, `unpaired` → `PairingPage` shows "Leaneo Connect đã bị huỷ ghép nối."
- Huỷ ghép nối: loop stops, `DeviceService.unpair` (best effort, logged if it fails), credentials and key deleted.
- `ConnectionBloc` drives the repository (`ConnectionStarted`, `ConnectionPaired`, `ConnectionReconnectRequested`, `ConnectionUnpaired`) and mirrors `changes`; `ConnectionPanel` shows the error message when not connected.
- `events` feed the printers (`printer.config_changed`) and the print jobs (`job.created`); `connected` triggers a full printer sync and the pending jobs fetch.
- Auto start at Windows login: see `docs/tray.md`.
- To check on Windows: reconnection after the mock or the network goes down (spec A7).
