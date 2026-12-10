# windows_core

Windows core of Leaneo Connect: a .NET Native AOT library (`native/WindowsCore`) with a C ABI, called through `dart:ffi`. Printers, silent printing, CNG/TPM keys, DPAPI. No server config: the app passes what it needs.

## Layout

One folder per area (`common`, `printer`, later `crypto`, `protection`, `nfc`, ...) in each layer. An area depends only on `common`, never on another area.

```
src/
├── windows_core.h              # entry for ffigen: includes the area headers
├── common.h                    # wc_version, wc_free
└── printer.h                   # wc_list_printers, wc_print_pdf
native/WindowsCore/
├── WindowsCore.csproj
├── Common/                     # CommonExports.cs, NativeErrors.cs, shared helpers
├── Printer/                    # PrinterExports.cs, PrinterDiscovery.cs (list), PdfPrinter.cs (print)
└── Crypto/  Protection/
lib/
├── windows_core.dart           # public Dart API: exports every class of every area
└── src/
    ├── bindings_generated.dart # generated
    ├── common/                 # native_strings.dart (UTF-8 / wc_free), windows_library.dart
    └── printer/                # windows_printers.dart (list), windows_printing.dart (print), models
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
| `char *wc_list_printers(void)` | Printers as a JSON array | Stub (`[]`) |
| `int32_t wc_print_pdf(const char *printer_name, const char *pdf_path)` | `0` or error code | Stub (`-1`) |
| `void wc_free(void *ptr)` | Frees a returned string | Done |

Error codes: `-1` = not implemented.

## Commands

```bash
dart run ffigen --config ffigen.yaml                        # regenerate bindings
dotnet publish native/WindowsCore -c Release -r win-x64   # build the DLL (Windows)
dart test                                                   # Windows only
```
