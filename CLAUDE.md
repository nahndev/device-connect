# Leaneo Connect - Printer and devices

Windows app (Microsoft Store) that receives print jobs from Leaneo and prints them silently. Flutter (Dart) + Bloc at the repo root, .NET Native AOT core via `dart:ffi` in `packages/windows_core`, Mercure for real-time jobs, MSIX packaging. Server (PHP / Symfony + Mercure hub) is not in this repo.

## Rules - MUST APPLY IT, HIGHEST PRIORITY

- Must apply rules in `./RULE.md`

## Commands

- `flutter pub get`, `flutter analyze`, `flutter test`, `dart format lib test` (page width 120)
- Run (Windows only): `flutter run -d windows --dart-define-from-file=config/local.env`
- Bindings after editing the C header: `cd packages/windows_core && dart run ffigen --config ffigen.yaml`
- Store build (Windows only): `flutter build windows --dart-define-from-file=config/production.env`, then `dart run msix:create`
- The dev machine is macOS: building the .NET core, `flutter build windows` and MSIX cannot run here; say so instead of claiming they pass.

## Reference (read when needed)

- Tech stack, folder structure, running the project: `README.md`
- Config keys and environments: `docs/config.md`
- Functional spec (Vietnamese): `Leaneo Connect - Printer and devices.md` — Part A (Connect app), Part B (Leaneo side), §4 security / job flow / config, §5 tech stack
- Features: `docs/pairing.md`, `docs/connection.md`, `docs/tray.md`, `docs/printers.md`, `docs/print-jobs.md`, `docs/diagnostics.md`
- Native core (C ABI spec and FFI rules): `packages/windows_core/README.md`
- Task list: `TASKS.md`

## Skills

- Add a new feature (`lib/features/<feature>`, bloc): `/feature`
- Add or change a native Windows function (`windows_core`): `/native`
- Add a new local package (`packages/<name>`): `/package`
- Create a ticket (create only, do not implement): `/ticket`
- Cut a release (bump versions, open next changelogs): `/release`
- Commit pending changes (Conventional Commits): `/commit`

## IMPORTANT

- I using a private network, block some dns. So if api timeout please ask me to open dns
