# Tray

`lib/features/tray`: tray icon and main window visibility (spec A3, A7).

- `TrayBloc` follows `ConnectionBloc` and shows the icon of its status; started app-wide in `lib/app/di.dart`.
- Icons: `assets/tray/{connected,reconnecting,failed}.ico` (Leaneo mark on a white circle + green / orange / red dot). `unpaired` uses `failed`.
- Left click: open the window. Right click: Mở Leaneo Connect, Kết nối lại, Thoát.
- Closing the window hides it to the tray; only Thoát quits.
- Start at login (spec A7): the MSIX `startup_task` (`pubspec.yaml`, task `LeaneoConnect`) starts the app with `--autostart` (`tray_constants.dart`). `main.dart` then does not show the window; `TrayBloc(startHidden: true)` shows it only if the Connect is not paired. The user can turn it off in Settings > Apps > Startup, or with the **Khởi động cùng Windows** switch on the main window (`lib/features/startup`, see below). Unpackaged runs (`flutter run`) are not registered.
- The runner window is created hidden (`windows/runner/flutter_window.cpp`); `main.dart` shows it through `window_manager`. Opening the app again while it runs brings the window forward (`SendAppLinkToInstance` in `windows/runner/main.cpp`).
- `TrayRepositoryImpl` wraps `tray_manager` and `window_manager`; tests use `FakeTrayRepository` (`test/fakes.dart`).

## Start with Windows switch

`lib/features/startup`: `StartupSection` on `HomePage`, `StartupBloc` (provided in the widget), `StartupRepositoryImpl` over `WindowsStartupTask` (`windows_core`, MSIX `StartupTask`, task id `startupTaskId` = `msix_config.startup_task.task_id`).

- `enabled` / `disabled`: the switch changes it (no prompt for desktop apps).
- `disabledByUser`: turned off in Windows Settings; Windows lets only the user turn it back on there, so the switch is locked and a button opens `ms-settings:startupapps`.
- `disabledByPolicy` / `enabledByPolicy`: locked.
- `unavailable`: not run from the MSIX package (`flutter run`); locked.
- Reloaded when the window comes back to the front (`AppLifecycleListener.onResume`).

## Current state

- Done: icon per status, menu, hide on close, start hidden at Windows login, in-app start with Windows switch.
- To check on Windows: the MSIX starts at login in the tray; turning it off in Settings > Apps > Startup; the in-app switch turns it on and off and follows changes made in Windows Settings.
