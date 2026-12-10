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

- One SSE subscription to `MERCURE_HUB_URL` with the access token; outbound only, no polling.
- Topic `MERCURE_TOPIC_FORMAT` (`{connectId}`); events `MERCURE_EVENT_NEW_JOB`, `MERCURE_EVENT_CONFIG_CHANGED`.
- Reconnect with exponential backoff (max `RECONNECT_MAX_DELAY_SECONDS`), send `Last-Event-ID`, then fetch pending jobs and reconcile printers.
- Token expired → sign a new JWT; refused (revoked) → `failed` and back to pairing.
- Starts with Windows (MSIX startup task).

## Current state

- Done: `ConnectionBloc` (`ConnectionReconnectRequested` only sets `reconnecting`), `ConnectionPanel` (status, name, site, version, Huỷ ghép nối), `MercureEvent`, tray ([tray.md](tray.md)).
- To do: Mercure client, token interceptor, reconnect loop, unpair API, auto start.
