import 'dart:async';

import '../domain/printer_log.dart';
import '../domain/printer_log_entry.dart';
import '../printers_constants.dart';

class MemoryPrinterLog implements PrinterLog {
  final _entries = <String, List<PrinterLogEntry>>{};
  final _updates = StreamController<String>.broadcast();

  @override
  void add(String printerId, PrinterLogEntry entry) {
    _entries[printerId] = [entry, ...?_entries[printerId]].take(maxPrinterLogLines).toList();
    _updates.add(printerId);
  }

  /// Subscribes to updates as soon as listened to, so none is missed after the current entries.
  @override
  Stream<List<PrinterLogEntry>> watch(String printerId) {
    StreamSubscription<String>? updates;
    late final StreamController<List<PrinterLogEntry>> controller;
    controller = StreamController(
      onListen: () {
        controller.add(_entries[printerId] ?? const []);
        updates = _updates.stream.where((id) => id == printerId).listen((id) => controller.add(_entries[id]!));
      },
      onCancel: () => updates?.cancel(),
    );
    return controller.stream;
  }
}
