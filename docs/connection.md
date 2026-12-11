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

- Done: `ConnectionBloc` (loads saved credentials on `ConnectionStarted`, `ConnectionPaired` sets `reconnecting` until Mercure exists, `ConnectionUnpaired` clears the credentials, `ConnectionReconnectRequested` only sets `reconnecting`), `ConnectionPanel` (status, name, customer, site, version, Huỷ ghép nối), `MercureEvent`, tray ([tray.md](tray.md)).
- Done (core): `TokenProvider` and `AuthInterceptor` ([pairing.md](pairing.md)).
- To do: Mercure client, reconnect loop listening to `TokenProvider.revocations`, unpair API, auto start.
