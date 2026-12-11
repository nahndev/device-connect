import 'dart:isolate';

import 'package:windows_core/windows_core.dart';

import '../errors/app_error.dart';
import '../errors/error_codes.dart';

/// Silent PDF printing, shared by the test page and print jobs. Throws [AppError].
abstract interface class PdfPrinter {
  Future<void> printPdf(String printerName, String pdfPath);
}

/// [PdfPrinter] through `windows_core`, off the UI isolate.
class WindowsPdfPrinter implements PdfPrinter {
  const WindowsPdfPrinter();

  @override
  Future<void> printPdf(String printerName, String pdfPath) async {
    try {
      await Isolate.run(() => WindowsPrinting.printPdf(printerName, pdfPath));
    } on WindowsCoreException catch (error) {
      throw AppError(
        error.code == WindowsCoreException.printerNotFound ? ErrorCode.printerNotFound : ErrorCode.printFailed,
        error,
      );
    }
  }
}
