#ifndef WINDOWS_CORE_PROTECTION_H
#define WINDOWS_CORE_PROTECTION_H

#include <stdint.h>

// native/WindowsCore/Protection

// Encrypts UTF-8 text for the current Windows user (DPAPI). Returns 0 on success, otherwise an error code.
// On success *out_protected is the base64 ciphertext, released with wc_free.
int32_t wc_protect(const char *plain_text, char **out_protected);

// Decrypts base64 from wc_protect. Returns 0 on success, otherwise an error code.
// On success *out_plain_text is the UTF-8 text, released with wc_free.
int32_t wc_unprotect(const char *protected_base64, char **out_plain_text);

#endif
