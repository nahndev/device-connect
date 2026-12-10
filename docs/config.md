# Config

`config/<env>.env` (spec §4.3), read by `AppConfig` (`lib/core/config/app_config.dart`). No secrets.

| Env | Host |
| --- | --- |
| `local` | `http://localhost:8000`, Mercure `http://localhost:51338` |
| `staging` | `https://preproddev.leaneo.com` |
| `production` | `https://www.leaneo.com` |

| Group | Keys |
| --- | --- |
| Servers | `WEB_BASE_URL`, `API_BASE_URL`, `MERCURE_HUB_URL` |
| Endpoints | `ENDPOINT_PAIR`, `ENDPOINT_CONNECT_PAGE`, `ENDPOINT_TOKEN`, `ENDPOINT_JOB_DETAIL`, `ENDPOINT_JOB_STATUS`, `ENDPOINT_PRINTERS_SYNC` |
| Mercure | `MERCURE_TOPIC_FORMAT`, `MERCURE_EVENT_NEW_JOB`, `MERCURE_EVENT_CONFIG_CHANGED` |
| Codes | `PAIRING_CODE_LENGTH`, `PAIRING_CODE_ALPHABET`, `PAIRING_CODE_GROUP_SIZE`, `API_DATA_VERSION` |
| App | `DEEP_LINK_SCHEME`, `DEEP_LINK_CALLBACK_PATH`, `OAUTH_CLIENT_ID`, `OAUTH_SCOPE`, `CONNECT_TIMEOUT_SECONDS`, `RECONNECT_MAX_DELAY_SECONDS` |

- Endpoint paths and Mercure event names are placeholders until the backend contract is fixed.
- New key: add it to every `config/*.env`, `AppConfig` and `test/helpers.dart`.
