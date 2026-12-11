# Pairing

`lib/features/pairing`: attaches Connect to one site of one customer (spec A2, §4.1). Shows `PairingPage` until paired.

## 1. Get a pairing ticket

- **Code**: 9 chars Crockford Base32 (`pairingCodeAlphabet`), shown `XXX-XXX-XXX`, case-insensitive, 15 min, single use → `DeviceService.pair`.
- **Browser**: OAuth 2.0 + PKCE on `SERVER_CONNECT_PAGE_URL`, returns to `leaneo-connect:/auth`.

## 2. Register the device

1. `windows_core` creates a non-exportable ECDSA P-256 key in CNG (TPM when available).
2. Connect sends ticket + public key + device info; Leaneo returns `connectId`.
3. Access token (15 min) and `mercure_token` from `DeviceService.requestToken`: OAuth 2.0 client credentials form with a signed JWT (`private_key_jwt`). No password or refresh token stored.

Unpaired in Leaneo → tokens refused, Mercure closed, back to `PairingPage`.

## Current state

- Done (code): `PairingBloc` normalizes and validates the code, then calls `PairingRepository.pairWithCode`: `DeviceKey.ensure` and `publicJwk` (`WindowsDeviceKey`, CNG via `windows_core` in an isolate), device info (`Platform.localHostname`, `Platform.operatingSystemVersion`, `AppConfig.appVersion`), `DeviceService.pair`, then `CredentialsStore.save`. Errors stay `AppError` (`invalidPairingCode`, `pairingRateLimited`, `noNetwork`, `deviceKeyFailed`, `serverError` for an incomplete response).
- On success `PairingPage` sends `ConnectionPaired`; at startup `ConnectionBloc` reads the saved credentials (`ConnectionStarted`) and opens `HomePage` directly. Unpair clears the credentials.
- Storage: `credentials.dat` in the app support folder, DPAPI-encrypted.
- To do: browser flow and deep link; unpair calling `DeviceService.unpair` and deleting the key (step 5). The browser button is disabled until the OAuth flow exists.
