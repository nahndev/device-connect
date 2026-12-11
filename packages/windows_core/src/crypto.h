#ifndef WINDOWS_CORE_CRYPTO_H
#define WINDOWS_CORE_CRYPTO_H

#include <stdint.h>

// native/WindowsCore/Crypto
// Device key: non-exportable ECDSA P-256 in CNG for the current user, in the TPM when available.
// key_name is chosen by the app. Creating a TPM key may take seconds: call off the UI thread.

// Creates the key if missing. Returns 0 on success, otherwise an error code.
// *out_is_hardware is 1 when the key is in the TPM (Platform Crypto Provider), 0 when in software.
int32_t wc_key_ensure(const char *key_name, int32_t *out_is_hardware);

// Public key as a JWK JSON object {"kty":"EC","crv":"P-256","x":...,"y":...}, released with wc_free.
// Returns 0 on success, otherwise an error code.
int32_t wc_key_public_jwk(const char *key_name, char **out_jwk);

// ES256 signature of UTF-8 data (e.g. a JWS signing input): base64url of r||s (64 bytes), released with wc_free.
// Returns 0 on success, otherwise an error code.
int32_t wc_key_sign(const char *key_name, const char *data, char **out_signature);

// Deletes the key; 0 also when it does not exist. Returns 0 on success, otherwise an error code.
int32_t wc_key_delete(const char *key_name);

#endif
