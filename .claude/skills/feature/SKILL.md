---
name: feature
description: Add a new feature to the Flutter app (lib/features/<feature> with data/domain/presentation and a bloc). Use when asked to create/add a new feature or screen area.
---

# Add a new feature

Argument: `<feature>` — feature name in `snake_case` (see `RULE.md` at the repo root for naming conventions).

## Steps

1. Create `lib/features/<feature>/` using this layout:

   ```
   <feature>/
   ├── data/
   │   └── <feature>_repository_impl.dart     # API (dio), Mercure, native (leaneo_windows)
   ├── domain/
   │   ├── <entity>.dart                       # Equatable, immutable
   │   └── <feature>_repository.dart           # abstract interface class
   └── presentation/
       ├── bloc/
       │   ├── <feature>_bloc.dart
       │   ├── <feature>_event.dart            # part of; sealed base, past-tense events
       │   └── <feature>_state.dart            # part of; status enum or sealed states, copyWith
       └── view/
           └── <feature>_page.dart
   ```

   Follow `lib/features/pairing/presentation/bloc/` as the reference for bloc/event/state.

2. `domain/` is pure Dart (no Flutter, dio or FFI imports). `data/` maps every failure to `AppError` with an `ErrorCode` (add new codes in `lib/core/errors/error_codes.dart`).
3. Server-dependent values (endpoints, event names) go to `config/*.env` + `AppConfig` + `test/helpers.dart`, never hard-coded.
4. Register:
   - Repository: `RepositoryProvider` in `lib/app/di.dart`.
   - Bloc: app-wide → `MultiBlocProvider` in `lib/app/di.dart`; screen-scoped → `BlocProvider` in the page.
5. Tests under `test/features/<feature>/`: `bloc_test` for the bloc (fake repository), unit tests for the repository, a widget test for the page.
6. Write or update `docs/<feature>.md` (use `-` in doc names, e.g. `print-jobs.md`): purpose, spec sections, rules, current state.
7. Verify: `flutter analyze && flutter test && dart format lib test`.

## Notes

- A feature may import another feature's `domain/` and blocs, never its `data/` or `view/`.
- Widgets never call repositories, dio or `leaneo_windows`; they dispatch events to the bloc.
- Blocking native calls (printing) run off the UI isolate, inside `data/`.
