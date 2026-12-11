import 'printer_log_entry.dart';

/// Per-printer log kept in memory, newest first; written by printers and print jobs.
abstract interface class PrinterLog {
  void add(String printerId, PrinterLogEntry entry);

  /// The current entries, then each update.
  Stream<List<PrinterLogEntry>> watch(String printerId);
}
