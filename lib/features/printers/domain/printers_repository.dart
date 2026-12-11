import 'printer.dart';

/// Windows printers merged with their Leaneo settings, kept in sync with Leaneo (spec A4, B3).
abstract interface class PrintersRepository {
  /// The list after each change; an `AppError` when Windows printers cannot be read.
  Stream<List<Printer>> get printers;

  /// The last list sent on [printers].
  List<Printer> get current;

  /// Reads the printers, then watches Windows and Leaneo for changes.
  Future<void> start();

  /// Reads the Windows printers again.
  Future<void> refresh();

  Future<void> rename(String printerId, String displayName);

  Future<void> setEnabled(String printerId, {required bool isEnabled});

  /// Prints the bundled test page; throws `AppError` on failure. The result is also logged.
  Future<void> printTestPage(String printerId);

  Future<void> dispose();
}
