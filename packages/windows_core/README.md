# windows_core

Windows core of Leaneo Connect: a .NET Native AOT library (`native/WindowsCore`) with a C ABI, called through `dart:ffi`. Printers, silent printing, CNG/TPM keys, DPAPI. No server config: the app passes what it needs.

## Layout

One folder per area (`common`, `printer`, `crypto`, `protection`, `startup`, later `nfc`, ...) in each layer. An area depends only on `common`, never on another area.

```
src/
├── windows_core.h              # entry for ffigen: includes the area headers
├── common.h                    # wc_version, wc_free
├── crypto.h                    # wc_key_ensure, wc_key_public_jwk, wc_key_sign, wc_key_delete
├── printer.h                   # wc_list_printers, wc_wait_printer_change, wc_print_pdf
├── protection.h                # wc_protect, wc_unprotect
└── startup.h                   # wc_get_startup_task_state, wc_set_startup_task_enabled
native/WindowsCore/
├── WindowsCore.csproj
├── Common/                     # CommonExports.cs, NativeErrors.cs, NativeException.cs, NativeCall.cs (export try/catch)
├── Printer/                    # PrinterExports.cs, PrinterDiscovery.cs (list), PrinterWatcher.cs (changes),
│                               # PdfPrinter.cs (Windows.Data.Pdf + GDI), PrintDocument.cs (GDI job),
│                               # Winspool.cs, Gdi32.cs (P/Invoke)
├── Protection/                 # ProtectionExports.cs, DataProtection.cs (DPAPI), Crypt32.cs (P/Invoke)
├── Startup/                    # StartupExports.cs, AppStartupTask.cs (MSIX StartupTask), Kernel32.cs (package identity)
└── Crypto/                     # CryptoExports.cs, DeviceKey.cs (CNG/TPM), PublicJwk.cs (JSON context)
lib/
├── windows_core.dart           # public Dart API: exports every class of every area
└── src/
    ├── bindings_generated.dart # generated
    ├── common/                 # native_strings.dart (UTF-8 / wc_free / out params), windows_core_exception.dart, windows_library.dart
    ├── crypto/                 # windows_keys.dart (device key)
    ├── printer/                # windows_printers.dart (list), windows_printing.dart (print), models
    ├── protection/             # windows_protection.dart (DPAPI)
    └── startup/                # windows_startup_task.dart (MSIX startup task)
test/                           # <area>_test.dart
hook/build.dart                 # dotnet publish (Windows targets only)
```

### Adding an area (e.g. `nfc`)

1. `src/nfc.h`, plus one `#include` in `src/windows_core.h`.
2. `native/WindowsCore/Nfc/NfcExports.cs` and its logic files.
3. Regenerate bindings.
4. `lib/src/nfc/windows_nfc.dart`, plus one `export` in `lib/windows_core.dart`.
5. `test/nfc_test.dart` and the Spec rows below.

No other area changes.

## Rules

- Each area header `src/<area>.h` and its `native/WindowsCore/<Area>/<Area>Exports.cs` stay in sync; regenerate bindings after each header change and commit them.
- Exports: prefix `wc_`, return `int32_t` (`0` = success), catch every exception.
- Strings UTF-8; returned strings are freed with `wc_free`. Lists are JSON.
- Native AOT only: no reflection (use `System.Text.Json` source generators).

## Spec

| Function | Returns | Status |
| --- | --- | --- |
| `char *wc_version(void)` | Library version | Stub |
| `int32_t wc_list_printers(char **out_json)` | `0` and `[{"id","name","status","isDefault"}]`; `id` = SHA-256 hex of driver + port; `status` = `ready` / `busy` / `offline` / `error` | Implemented, not yet built on Windows |
| `int32_t wc_wait_printer_change(int32_t timeout_ms, int32_t *out_changed)` | `0`, `*out_changed` = `1` on add / remove / rename / state change, `0` on timeout; handle kept between calls | Implemented, not yet built on Windows |
| `int32_t wc_print_pdf(const char *printer_name, const char *pdf_path)` | `0` or error code; pages fitted to the printable area, default printer settings, rendered at ≤ 300 dpi | Implemented, not yet built on Windows |
| `int32_t wc_protect(const char *plain_text, char **out_protected)` | `0` and base64 ciphertext in `*out_protected` (DPAPI, current user), or error code | Implemented, not yet built on Windows |
| `int32_t wc_unprotect(const char *protected_base64, char **out_plain_text)` | `0` and UTF-8 text in `*out_plain_text`, or error code | Implemented, not yet built on Windows |
| `int32_t wc_key_ensure(const char *key_name, int32_t *out_is_hardware)` | `0`, creates the ECDSA P-256 key if missing (TPM, else software KSP, non-exportable); `*out_is_hardware` = `1` in the TPM | Implemented, not yet built on Windows |
| `int32_t wc_key_public_jwk(const char *key_name, char **out_jwk)` | `0` and `{"kty":"EC","crv":"P-256","x","y"}` (base64url) in `*out_jwk` | Implemented, not yet built on Windows |
| `int32_t wc_key_sign(const char *key_name, const char *data, char **out_signature)` | `0` and ES256 signature of UTF-8 `data`, base64url of r‖s (64 bytes) | Implemented, not yet built on Windows |
| `int32_t wc_key_delete(const char *key_name)` | `0`, also when the key does not exist | Implemented, not yet built on Windows |
| `int32_t wc_get_startup_task_state(const char *task_id, int32_t *out_state)` | `0` and the MSIX startup task state in `*out_state`: `0` disabled, `1` disabled by user, `2` enabled, `3` disabled by policy, `4` enabled by policy (`WC_STARTUP_*`); `-9` when not run from the MSIX package | Implemented, not yet built on Windows |
| `int32_t wc_set_startup_task_enabled(const char *task_id, int32_t is_enabled, int32_t *out_state)` | `0` and the new state in `*out_state`; enabling needs state `0` (no prompt for desktop apps); a task disabled by the user or by policy is left as is | Implemented, not yet built on Windows |
| `void wc_free(void *ptr)` | Frees a returned string | Done |

Error codes (`NativeErrors.cs`, `WindowsCoreException`): `0` = success, `-1` = not implemented, `-2` = invalid argument (null, not base64), `-3` = protection failed (DPAPI error, data from another user or machine), `-4` = key not found, `-5` = key operation failed (CNG/TPM error), `-6` = printer not found, `-7` = PDF missing or invalid, `-8` = spooler or GDI error, `-9` = not run from the MSIX package (no package identity), `-10` = startup task error (unknown task id, WinRT error).

Out-param strings are set only on success; Dart reads them with `takeNativeOutString` and checks codes with `checkNativeCode`.

C# exports run through `NativeCall` (`NativeException` → its code, anything else → the area's fallback code).

Keys are per Windows user. Creating a TPM key may take seconds: call `wc_key_*` off the UI isolate.

## Commands

```bash
dart run ffigen --config ffigen.yaml                        # regenerate bindings
dotnet publish native/WindowsCore -c Release -r win-x64   # build the DLL (Windows)
dart test                                                   # Windows only
```
