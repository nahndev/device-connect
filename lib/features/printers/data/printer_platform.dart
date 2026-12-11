import 'dart:convert';
import 'dart:isolate';

import 'package:windows_core/windows_core.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/errors/error_codes.dart';
import '../domain/printer_status.dart';

typedef WindowsPrinter = ({String id, String name, PrinterStatus status});

/// Native printer list and change notifications, off the UI isolate. Throws [AppError]. Printing: `PdfPrinter`.
abstract interface class PrinterPlatform {
  Future<List<WindowsPrinter>> list();

  /// True when a printer was added, removed or changed within [timeout].
  Future<bool> waitForChange(Duration timeout);
}

class WindowsPrinterPlatform implements PrinterPlatform {
  const WindowsPrinterPlatform();

  @override
  Future<List<WindowsPrinter>> list() async {
    try {
      final json = await Isolate.run(WindowsPrinters.listJson);
      return [
        for (final item in (jsonDecode(json) as List).cast<Map<String, Object?>>())
          (
            id: item['id']! as String,
            name: item['name']! as String,
            status: PrinterStatus.values.asNameMap()[item['status']] ?? PrinterStatus.error,
          ),
      ];
    } on Object catch (error) {
      throw AppError(ErrorCode.printersUnavailable, error);
    }
  }

  @override
  Future<bool> waitForChange(Duration timeout) async {
    try {
      return await Isolate.run(() => WindowsPrinters.waitForChange(timeout));
    } on WindowsCoreException catch (error) {
      throw AppError(ErrorCode.printersUnavailable, error);
    }
  }
}
