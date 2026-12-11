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

- `PrinterPlatform` (`data/printer_platform.dart`): `WindowsPrinters.listJson`, `waitForChange`, `WindowsPrinting.printPdf`, each in `Isolate.run`; `WindowsCoreException` → `printersUnavailable`, `printerNotFound`, `printFailed`.
- `PrintersRepositoryImpl`:
  - Windows printers merged with settings: pending local change, else Leaneo setting, else Windows name / enabled;
  - a printer gone from Windows stays listed as `notFound` (status changes are logged);
  - watch loop: `waitForChange` (5 s) → re-read; full sync when the list or a status changed;
  - full sync on each (re)connection (`ConnectionRepository.connected`); a rename / toggle syncs that printer only when online, otherwise it stays pending (memory) until the next full sync; the sync response becomes the settings;
  - `printer.config_changed`: `{printers}` applied and logged, `{command: refresh}` re-reads, `{command: testPage, printerId}` prints the test page;
  - test page: `assets/print/test_page.pdf` copied to a temp file, printed, deleted in `finally`, result logged.
- `PrinterLog` / `MemoryPrinterLog`: per printer, newest first, at most `maxPrinterLogLines` (`printers_constants.dart`); step 7 adds job entries.
- UI: `PrintersBloc` follows `PrintersRepository.printers`; menu **In thử** (spinner, then SnackBar with the result) and **Xem log** (`PrinterLogDialog` + `PrinterLogBloc`).
- Settings are not persisted: after a restart the list shows Windows names until the first sync.
- Mock dashboard: rename / enable from the Leaneo side, test page and refresh commands.
- To check on Windows: real printer list and change notifications (`windows_core`).
