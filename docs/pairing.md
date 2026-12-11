# Pairing

`lib/features/pairing`: attaches Connect to one site of one customer (spec A2, §4.1). Shows `PairingPage` until paired.

## 1. Get a pairing ticket

- **Code**: 9 chars Crockford Base32 (`pairingCodeAlphabet`), shown `XXX-XXX-XXX`, case-insensitive, 15 min, single use → `DeviceService.pair`.
- **Browser**: OAuth 2.0 authorization code + PKCE (S256) on `SERVER_CONNECT_PAGE_URL`, returns to `leaneo-connect:/auth?code&state` → `DeviceService.pair` with `{authorizationCode, codeVerifier, redirectUri}`.
  - `OAuthFlow` (`data/oauth_flow.dart`): random verifier (43 chars) and `state` (`Pkce`), opens the page with `url_launcher` (`response_type=code`, `client_id` = `OAUTH_CLIENT_ID`, `redirect_uri`, `scope=print`, `state`, `code_challenge`, `code_challenge_method=S256`), waits for the link from `app_links` (10 min), checks `state`. `error=access_denied` → `pairingCancelled` (back to start, no error); other errors, wrong `state`, browser not opened or timeout → `browserPairingFailed`.
  - `PairingPage`: the button shows "Đang chờ xác nhận trong trình duyệt…" with **Huỷ**; its errors show under the button.
  - Windows: the MSIX declares the scheme (`msix_config.protocol_activation`); unpackaged runs register it in HKCU at startup (`registerUrlSchemeForDevelopment`, `win32_registry`). `windows/runner/main.cpp` calls `SendAppLinkToInstance()`: a second launch (the browser's link) hands the link to the running app (same exe) and exits, so the app is single-instance.

## 2. Register the device

1. `windows_core` creates a non-exportable ECDSA P-256 key in CNG (TPM when available).
2. Connect sends ticket + public key + device info; Leaneo returns `connectId`.
3. Access token (15 min) and `mercure_token` from `DeviceService.requestToken`: OAuth 2.0 client credentials form with a signed JWT (`private_key_jwt`). No password or refresh token stored.

Unpaired in Leaneo → tokens refused, Mercure closed, back to `PairingPage`.

Tokens at run time:
- `TokenProvider` (`lib/core/auth/`) builds the JWT (`iss` = `sub` = `connectId`, `aud` = `<SERVER_API_URL>/token`, `iat`, `exp` +60 s, random `jti`), signs it with `DeviceKey.sign`, and caches `access_token` and `mercure_token` until 60 s before `expires_in`. Concurrent callers share one request.
- `AuthInterceptor`, attached with `ApiClient.authenticate`, adds the Bearer token; on 401 it renews the token and retries once. Calls made with `isPublic: true` (`/pair`, `/token`, the diagnostics HEAD) carry no token, which avoids a loop through `/token`.
- `DEVICE_REVOKED` (from `/token` or any call) → `TokenProvider.revocations` fires; the connection loop (step 5) listens to it.

## Current state

- Done (code): `PairingBloc` normalizes and validates the code, then calls `PairingRepository.pairWithCode`: `DeviceKey.ensure` and `publicJwk` (`WindowsDeviceKey`, CNG via `windows_core` in an isolate), device info (`Platform.localHostname`, `Platform.operatingSystemVersion`, `AppConfig.appVersion`), `DeviceService.pair`, then `CredentialsStore.save`. Errors stay `AppError` (`invalidPairingCode`, `pairingRateLimited`, `noNetwork`, `deviceKeyFailed`, `serverError` for an incomplete response).
- On success `PairingPage` sends `ConnectionPaired`; at startup `ConnectionBloc` reads the saved credentials (`ConnectionStarted`) and opens `HomePage` directly. Unpair clears the credentials.
- Storage: `credentials.dat` in the app support folder, DPAPI-encrypted.
- Browser flow: `OAuthFlow` (PKCE S256, `state` check, 10 min wait, cancel), `PairingRepository.pairWithBrowser`; the mock serves the site picker.
- To check on Windows: scheme registration, link forwarding to the running app, the MSIX `protocol_activation`.
