# Diagnostics

`lib/features/diagnostics`: **Kiểm tra kết nối** (spec A6).

- `DiagnosticsRepositoryImpl` sends `HEAD` to `SERVER_API_URL`; any HTTP response = reachable.
- Causes: timeout / connection error → `noNetwork`, `407` or bad certificate → `proxyBlocked`, other failures → `invalidServerUrl`.
- `ConnectionCheckButton` shows the result in a snack bar.

## Current state

- Done: connection check.
- To do: test page and per-printer log (A6).
