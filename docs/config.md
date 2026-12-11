# Config

`config/<env>.env` (spec §4.3), read by `AppConfig` (`lib/core/config/app_config.dart`). Only what differs between environments; no secrets.

| Key | Meaning | Production |
| --- | --- | --- |
| `ENV` | Environment name | `production` |
| `SERVER_API_URL` | Root of the Connect API, prefix included | `https://www.leaneo.com/api/connect` |
| `SERVER_CONNECT_PAGE_URL` | Web page for browser pairing | `https://www.leaneo.com/settings/printing/connect` |
| `MERCURE_HUB_URL` | Mercure hub | `https://mercure.leaneo.com/.well-known/mercure` |
| `OAUTH_CLIENT_ID` | Client id Leaneo registered for browser pairing | `leaneo-connect` |

Hosts: `local` → `http://localhost:8000` (Mercure `:51338`), `staging` → `https://preproddev.leaneo.com` (Mercure `mercure.preprod.leaneo.com`).

A new backend can mount the API under any prefix: only `SERVER_API_URL` changes, the paths after it stay.

## API contract (in code)

Same in every environment, shared with Leaneo and `mock/`. A change needs a new build anyway, since config is compiled in.

| What | Where |
| --- | --- |
| REST calls after `SERVER_API_URL`, one service per group | `DeviceService` (`/pair`, `/token`, `/unpair`, `lib/core/network/services/`), `PrintJobsService` (`/jobs...`, `features/print_jobs/data/`), `PrintersService` (`/printers/sync`, `features/printers/data/`) |
| Mercure topic, event names | `MercureContract` (`lib/core/network/mercure/mercure_contract.dart`) |
| Data version, timeout, error mapping | `ApiClient` (`lib/core/network/api_client.dart`) |
| Pairing code format, deep link, OAuth scope | `lib/features/pairing/pairing_constants.dart` |

- New environment-dependent key: add it to every `config/*.env`, `AppConfig` and `test/helpers.dart`.
