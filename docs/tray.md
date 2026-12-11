# Tray

`lib/features/tray`: tray icon and main window visibility (spec A3, A7).

- `TrayBloc` follows `ConnectionBloc` and shows the icon of its status; started app-wide in `lib/app/di.dart`.
- Icons: `assets/tray/{connected,reconnecting,failed}.ico` (Leaneo mark on a white circle + green / orange / red dot). `unpaired` uses `failed`.
- Left click: open the window. Right click: Mở Leaneo Connect, Kết nối lại, Thoát.
- Closing the window hides it to the tray; only Thoát quits.
- Start at login (spec A7): the MSIX `startup_task` (`pubspec.yaml`, task `LeaneoConnect`) starts the app with `--autostart` (`tray_constants.dart`). `main.dart` then does not show the window; `TrayBloc(startHidden: true)` shows it only if the Connect is not paired. The user can turn it off in Settings > Apps > Startup. Unpackaged runs (`flutter run`) are not registered.
- The runner window is created hidden (`windows/runner/flutter_window.cpp`); `main.dart` shows it through `window_manager`. Opening the app again while it runs brings the window forward (`SendAppLinkToInstance` in `windows/runner/main.cpp`).
- `TrayRepositoryImpl` wraps `tray_manager` and `window_manager`; tests use `FakeTrayRepository` (`test/fakes.dart`).

## Current state

- Done: icon per status, menu, hide on close, start hidden at Windows login.
- To check on Windows: the MSIX starts at login in the tray; turning it off in Settings > Apps > Startup.
