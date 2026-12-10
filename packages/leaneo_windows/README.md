# leaneo_windows

Windows core of Leaneo Connect: a .NET Native AOT library (`native/LeaneoWindows`) with a C ABI, called through `dart:ffi`. Printers, silent printing, CNG/TPM keys, DPAPI. No server config: the app passes what it needs.

## Layout

```
native/LeaneoWindows/
├── Exports.cs                 # C ABI entry points
├── Printers/  Printing/  Crypto/  Protection/
src/leaneo_windows.h           # C header, source for ffigen
hook/build.dart                # dotnet publish (Windows targets only)
lib/leaneo_windows.dart        # public Dart API
lib/leaneo_windows_bindings_generated.dart   # generated
```

## Rules

- Header and `Exports.cs` stay in sync; regenerate bindings after each header change and commit them.
- Exports: prefix `lw_`, return `int32_t` (`0` = success), catch every exception.
- Strings UTF-8; returned strings are freed with `lw_free`. Lists are JSON.
- Native AOT only: no reflection (use `System.Text.Json` source generators).

## Spec

| Function | Returns | Status |
| --- | --- | --- |
| `char *lw_version(void)` | Library version | Stub |
| `char *lw_list_printers(void)` | Printers as a JSON array | Stub (`[]`) |
| `int32_t lw_print_pdf(const char *printer_name, const char *pdf_path)` | `0` or error code | Stub (`-1`) |
| `void lw_free(void *ptr)` | Frees a returned string | Done |

Error codes: `-1` = not implemented.

## Commands

```bash
dart run ffigen --config ffigen.yaml                        # regenerate bindings
dotnet publish native/LeaneoWindows -c Release -r win-x64   # build the DLL (Windows)
dart test                                                   # Windows only
```
