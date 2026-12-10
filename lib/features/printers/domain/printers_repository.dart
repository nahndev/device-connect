import 'printer.dart';

abstract interface class PrintersRepository {
  /// Printers installed in Windows, with their local settings.
  Future<List<Printer>> listPrinters();

  Future<void> rename(String printerId, String displayName);

  Future<void> setEnabled(String printerId, {required bool isEnabled});
}
