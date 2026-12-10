# Tray

`lib/features/tray`: tray icon and main window visibility (spec A3, A7).

- `TrayBloc` follows `ConnectionBloc` and shows the icon of its status; started app-wide in `lib/app/di.dart`.
- Icons: `assets/tray/{connected,reconnecting,failed}.ico` (Leaneo mark on a white circle + green / orange / red dot). `unpaired` uses `failed`.
- Left click: open the window. Right click: Mở Leaneo Connect, Kết nối lại, Thoát.
- Closing the window hides it to the tray; only Thoát quits.
- `TrayRepositoryImpl` wraps `tray_manager` and `window_manager`; tests use `FakeTrayRepository` (`test/fakes.dart`).

## Current state

- Done: icon per status, menu, hide on close.
- To do: start hidden when launched at Windows login.
