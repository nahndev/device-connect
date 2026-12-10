---
name: native
description: Add or change a function of the Windows core (packages/windows_core) - C header, C# export, ffigen bindings and Dart API. Use when asked to call a Windows API, add a native function, or change the FFI ABI.
---

# Add a native function to windows_core

Argument: what the function does. Read `packages/windows_core/README.md` (rules + Spec) first.

## Steps

Layout: one folder per area in each layer (header, C#, Dart, test); an area depends only on `common`, never on another area. See Layout in `packages/windows_core/README.md`.

1. **Header** — declare it in the area header `packages/windows_core/src/<area>.h` (new area → new header, `#include`d from `src/windows_core.h`):
   - Name `wc_<verb>_<noun>`, C types only (`int32_t`, `const char *`, `char **` out params).
   - Fallible functions return `int32_t` (`0` = success); results through out params or a returned `char *` (UTF-8, freed with `wc_free`).
   - Lists and records as JSON strings.
2. **C#** — implement it in `native/WindowsCore/`:
   - Entry point in the area's `<Area>/<Area>Exports.cs`: `[UnmanagedCallersOnly(EntryPoint = "wc_...")]`, wrapping everything in `try/catch` and returning an error code; no exception crosses the ABI.
   - Logic in the same area folder (`Printer/`, `Crypto/`, `Protection/`, ...), one class per use (e.g. listing printers, printing a PDF), one type per file; shared helpers and error codes in `Common/`.
   - Native AOT safe: `System.Text.Json` source-generated contexts, no reflection, no dynamic code. Win32 via `[LibraryImport]` (source-generated P/Invoke).
   - No server config, tokens or document content in logs.
3. **Bindings** — `cd packages/windows_core && dart run ffigen --config ffigen.yaml`; commit `lib/src/bindings_generated.dart`.
4. **Dart API** — add a method to the class for that use in `lib/src/<area>/` (e.g. `lib/src/printer/windows_printing.dart`; new use → new class file in the area folder, new area → new folder; export each class from `lib/windows_core.dart`; reuse `takeNativeString` / `withNativeStrings` from `lib/src/common/native_strings.dart`): convert strings with `toNativeUtf8` / `malloc.free`, release returned strings with `wc_free`, decode JSON into plain Dart values. Only `lib/src/` calls the bindings.
5. **Spec** — add the function, its return values, JSON shape and error codes to the Spec table of `packages/windows_core/README.md`.
6. **Tests** — `packages/windows_core/test/<area>_test.dart` with `@TestOn('windows')`.
7. **Verify** — `dart analyze` in the package, `flutter analyze && flutter test` at the root. Building the DLL needs Windows + .NET SDK: say so in the report if it could not be built.

## Notes

- Blocking calls (printing, spooler) are called off the UI isolate by the app's `data/` layer (e.g. `Isolate.run`).
- Keep the header the source of truth: change the header first, then C#, then regenerate.
