# Contributing

## Naming Convention

- Files & folders:
  - Dart files and folders: `snake_case` (`pairing_bloc.dart`, `print_jobs/`)
  - One public widget, bloc or class per file, named after it (`PairingPage` → `pairing_page.dart`)
  - Bloc: `<name>_bloc.dart` + `part` files `<name>_event.dart`, `<name>_state.dart`
  - Repository: `<name>_repository.dart` (contract in `domain/`, implementation `<name>_repository_impl.dart` in `data/`)
  - Test: `<name>_test.dart`, mirroring the path under `lib/` (`test/features/pairing/pairing_bloc_test.dart`)
  - Constant file: `<name>_constants.dart`
  - C#: `PascalCase.cs`, one type per file, folders `PascalCase`
- Code (Dart):
  - Variables, functions, constants: `lowerCamelCase` (Dart style, no `UPPER_SNAKE_CASE`)
  - Class, enum, typedef, extension: `UpperCamelCase`
  - Boolean: prefix `is/has/can`
  - Bloc events: past tense, `<Subject><Verb>ed` (`PairingCodeSubmitted`, `ConnectionStatusChanged`)
  - Bloc states: `<Name>State` with a `status` enum, or a `sealed` hierarchy when states carry different data
  - Private members: `_name`
- Config keys (`config/*.env`, spec §4.3): `UPPER_SNAKE_CASE`
- C ABI functions: `wc_<verb>_<noun>` (`wc_list_printers`)

## Structure

- Feature-first: `lib/features/<feature>/{data,domain,presentation/{bloc,view}}`.
  - `domain/`: entities and repository contracts, pure Dart (no Flutter, dio or FFI imports).
  - `data/`: repository implementations, API services (`ApiClient`), Mercure, native calls (`windows_core`).
  - `presentation/`: blocs and widgets; depends on `domain/` only.
- A feature MAY import another feature's `domain/` and blocs; it MUST NOT import another feature's `data/` or `view/` internals.
- Code used by ≥ 2 features goes to `lib/core/` (non-UI) or `lib/shared/` (widgets); otherwise it stays in its feature.
- `packages/` hold code that must stay apart from the app: native/platform code (`windows_core`). `packages/` **must not** import the app.

## Constants rules

- SHOULD use a constant for:
  - a value whose meaning it cannot show by itself (e.g. `maxRecentJobs = 20`)
  - a fixed set of values, such as statuses (use an `enum`)
- MUST put only values that differ between environments (`SERVER_API_URL`, `SERVER_CONNECT_PAGE_URL`, `MERCURE_HUB_URL`, `OAUTH_CLIENT_ID`) in `config/*.env`, read through `AppConfig` (spec §4.3)
- MUST call the REST API only through a service per API group (`DeviceService` in `lib/core/network/services/`, `PrintJobsService`, `PrintersService` in their feature's `data/`), built on `ApiClient` (`lib/core/network/api_client.dart`: base URL, headers, error mapping, JSON body; never use `Dio` directly), owning its paths and endpoint-specific errors; Mercure topic and events from `MercureContract`, pairing code format from `pairing_constants.dart`; keep `mock/` in sync
- MUST put feature-specific constants in `<feature>_constants.dart`

- MUST NOT use a constant for a normal descriptive string (label, description, ...), even when it is repeated
- MUST NOT use a constant for a value that already shows its content (e.g. `zero = 0`)

## Enum rules

- MUST use Dart `enum` for a fixed set of values; use enhanced enums to carry data (e.g. a status with its tray color)
- MUST use `switch` expressions over enums and `sealed` classes so the analyzer checks every case

## Error rules

- MUST throw `AppError` with a code from `ErrorCode` (`lib/core/errors/`); never throw a bare `Exception`/`String`
- MUST map errors to `AppError` in `data/` (Mercure, native error codes); REST errors are mapped by `ApiClient`, endpoint-specific statuses passed as `errors`; blocs and widgets only see `AppError`
- MUST keep the `ErrorCode` in the bloc state and map it → display message in the view; error codes never carry user text
- Native: functions return an `int32_t` error code (`0` = success), never throw across the ABI

## Security rules

- MUST NOT log document content, PDFs, tokens, signed URLs or keys (spec §4.1)
- MUST delete temporary PDFs right after printing, also on failure
- MUST verify the PDF SHA-256 before printing
- MUST keep secrets out of `config/*.env` and the repo; keys are generated on the device (CNG/TPM), local config is protected with DPAPI
- The .NET core holds no server config; Flutter passes what it needs

## FFI rules

- Each area header `packages/windows_core/src/<area>.h` and its `native/WindowsCore/<Area>/<Area>Exports.cs` MUST stay in sync; areas depend only on `Common`/`common`, never on each other; regenerate bindings with ffigen after each header change and commit them
- Strings are UTF-8; strings returned by the library MUST be released with `wc_free`
- Only the package's `lib/src/` calls the generated bindings, one folder per native area and one class per use inside it (`printer/`: `WindowsPrinters`, `WindowsPrinting`, ...); the app imports `package:windows_core/windows_core.dart`
- Native calls that may block (printing, waiting on the spooler) MUST NOT run on the UI isolate
- Every exported function MUST catch all exceptions and turn them into an error code

## Comment rules

- MUST remove comment if code is clean.
- MUST remove comment only for explain.
- MUST comment only when truly necessary.
- MUST keep comment as short as possible.
- MUST NOT use this for self-explanatory values, such as the names of keys (Enter, Space, etc.).

## UI rules

- MUST use Material 3 widgets and `Theme.of(context)` (colors, text styles); no hard-coded colors or font sizes in widgets
- MUST NOT call repositories, dio or native code from widgets; go through the feature's bloc
- SHOULD use `context.select` / `buildWhen` to rebuild only what changed

## Branch & Commit

- Branch: `feat/…`, `fix/…`, `chore/…`
- Commit: Conventional Commits, scope = feature or area (`pairing`, `printers`, `print-jobs`, `connection`, `tray`, `native`, `config`)

## Coding Rules

- MUST working on `master`, don't checkout new branch
- MUST provide repositories and app-wide blocs in `lib/app/di.dart`; feature-scoped blocs with `BlocProvider` in the page
- MUST keep blocs free of Flutter imports (`package:flutter/...`) so they test with `bloc_test`
- MUST make states and events immutable (`final` fields, `Equatable`, `copyWith`)
- MUST write tests for blocs and repositories; widget tests for pages
- MUST pass `flutter analyze` and `dart format` (page width 120) before committing
