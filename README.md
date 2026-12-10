# Leaneo Connect - Printer and devices

Windows app (Microsoft Store) that receives print jobs from Leaneo and prints them silently. Spec (Vietnamese): [Leaneo Connect - Printer and devices.md](Leaneo%20Connect%20-%20Printer%20and%20devices.md).

## 1. Tech Stack

- App: Flutter (Windows desktop), `flutter_bloc`, `dio`, `tray_manager`, `window_manager`
- Windows core: .NET Native AOT DLL with a C ABI, called through `dart:ffi` ([packages/windows_core](packages/windows_core/README.md))
- Real-time jobs: Mercure (SSE over HTTPS); status back through the Leaneo REST API
- Packaging: MSIX, Microsoft Store
- Server (not in this repo): PHP / Symfony + Mercure hub

## 2. Structure

```
lib/
├── app/                  # App, DI, AppBlocObserver
├── core/                 # config, errors, logging, network (dio, mercure)
├── features/<feature>/   # data/, domain/, presentation/{bloc,view}
└── shared/widgets/
test/                     # mirrors lib/
config/                   # local.env, staging.env, production.env
packages/windows_core/  # Windows core
changelogs/               # tickets: <version>/<name>.md
docs/                     # config and features
```

## 3. Running the Project

Requires **Windows** with Flutter SDK, .NET SDK and Visual Studio (Desktop development with C++).

### Run

```bash
flutter pub get
flutter run -d windows --dart-define-from-file=config/local.env
```

### Check and test

Works on macOS/Linux too.

```bash
flutter analyze
dart format lib test
flutter test
```

### Release

```bash
flutter build windows --dart-define-from-file=config/production.env
dart run msix:create
```

## 4. Docs

- [Config](docs/config.md)
- Features: [pairing](docs/pairing.md), [connection](docs/connection.md), [tray](docs/tray.md), [printers](docs/printers.md), [print jobs](docs/print-jobs.md), [diagnostics](docs/diagnostics.md)
- Rules: [RULE.md](RULE.md)
