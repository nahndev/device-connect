---
name: native
description: Add or change a function of the Windows core (packages/leaneo_windows) - C header, C# export, ffigen bindings and Dart API. Use when asked to call a Windows API, add a native function, or change the FFI ABI.
---

# Add a native function to leaneo_windows

Argument: what the function does. Read `packages/leaneo_windows/README.md` (rules + Spec) first.

## Steps

1. **Header** — declare it in `packages/leaneo_windows/src/leaneo_windows.h`:
   - Name `lw_<verb>_<noun>`, C types only (`int32_t`, `const char *`, `char **` out params).
   - Fallible functions return `int32_t` (`0` = success); results through out params or a returned `char *` (UTF-8, freed with `lw_free`).
   - Lists and records as JSON strings.
2. **C#** — implement it in `native/LeaneoWindows/`:
   - Entry point in `Exports.cs`: `[UnmanagedCallersOnly(EntryPoint = "lw_...")]`, wrapping everything in `try/catch` and returning an error code; no exception crosses the ABI.
   - Logic in the matching folder (`Printers/`, `Printing/`, `Crypto/`, `Protection/`), one type per file.
   - Native AOT safe: `System.Text.Json` source-generated contexts, no reflection, no dynamic code. Win32 via `[LibraryImport]` (source-generated P/Invoke).
   - No server config, tokens or document content in logs.
3. **Bindings** — `cd packages/leaneo_windows && dart run ffigen --config ffigen.yaml`; commit `lib/leaneo_windows_bindings_generated.dart`.
4. **Dart API** — add a method to `LeaneoWindows` in `lib/leaneo_windows.dart`: convert strings with `toNativeUtf8` / `malloc.free`, release returned strings with `lw_free`, decode JSON into plain Dart values. Only this file calls the bindings.
5. **Spec** — add the function, its return values, JSON shape and error codes to the Spec table of `packages/leaneo_windows/README.md`.
6. **Tests** — `packages/leaneo_windows/test/` with `@TestOn('windows')`.
7. **Verify** — `dart analyze` in the package, `flutter analyze && flutter test` at the root. Building the DLL needs Windows + .NET SDK: say so in the report if it could not be built.

## Notes

- Blocking calls (printing, spooler) are called off the UI isolate by the app's `data/` layer (e.g. `Isolate.run`).
- Keep the header the source of truth: change the header first, then C#, then regenerate.
