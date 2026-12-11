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

- Done: `PairingBloc` normalizes and validates the code (`ErrorCode.invalidPairingCode`); `PairingPage` formats the code as typed (`PairingCodeFormatter`) and shows spec messages. The browser button is disabled until the OAuth flow exists.
- Storage: `CredentialsStore` (`FileCredentialsStore` + `DpapiDataProtector`) saves `credentials.dat` in the app support folder, DPAPI-encrypted; not yet called.
- To do: pairing repository, browser flow and deep link, unpair.
