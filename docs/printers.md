# Printers

`lib/features/printers`: lists Windows printers, syncs them with Leaneo, per-printer actions (spec A4, A6, B3).

## Identity

- Printer ID bound to device info (USB/WSD device id, or IP + port), never the name.
- One printer belongs to one Connect; a printer gone from Windows is marked *Not found*, never deleted.

## Sync

- Connect → Leaneo: list, status, Windows name, sent to `ENDPOINT_PRINTERS_SYNC` on each change.
- Display name and enabled: editable on both sides; Leaneo pushes `MERCURE_EVENT_CONFIG_CHANGED`; last change wins (server time).
- Offline changes are queued, then one full reconciliation on reconnect.

## Actions

Enable / disable, refresh status, rename (display name only), test page, view log.

## Current state

- Done: `lw_list_printers` stub (`[]`).
- To do: printer entity and repository, native enumeration and watching, sync queue, printer list, per-printer log.
