# Printers

`lib/features/printers`: lists Windows printers, syncs them with Leaneo, per-printer actions (spec A4, A6, B3).

## Identity

- Printer ID bound to device info (USB/WSD device id, or IP + port), never the name.
- One printer belongs to one Connect; a printer gone from Windows is marked *Not found*, never deleted.

## Sync

- Connect → Leaneo: list, status, Windows name, sent with `PrintersService.sync` on each change.
- Display name and enabled: editable on both sides; Leaneo pushes `printer.config_changed`; last change wins (server time).
- Offline changes are queued, then one full reconciliation on reconnect.

## Actions

Enable / disable, refresh status, rename (display name only), test page, view log.

## Current state

- Done: `Printer` entity, `PrintersRepositoryImpl` over `WindowsPrinters.listJson` (`[{id, name, status, isDefault}]`, `status` = `PrinterStatus` name), `PrintersBloc`, `PrintersSection` (list, enable switch, rename, refresh).
- Native (not yet built on Windows): enumeration (id = SHA-256 of driver + port), `WindowsPrinters.waitForChange`, `WindowsPrinting.printPdf`.
- Test page: the app prints the bundled `assets/print/test_page.pdf` with `printPdf` (no native test page).
- Display name and enabled are kept in memory until the sync exists.
- To do: watch loop in the app, sync queue, test page action and per-printer log (menu items disabled).
