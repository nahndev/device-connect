import 'dart:ffi';

import 'package:ffi/ffi.dart';

import 'leaneo_windows_bindings_generated.dart' as bindings;

/// Dart API over the .NET Native AOT library (Windows only).
abstract final class LeaneoWindows {
  static String version() => _takeString(bindings.lw_version());

  /// Printers installed in Windows, as a JSON array.
  static String listPrintersJson() => _takeString(bindings.lw_list_printers());

  /// Returns 0 on success, otherwise an error code.
  static int printPdf(String printerName, String pdfPath) {
    final printer = printerName.toNativeUtf8();
    final path = pdfPath.toNativeUtf8();
    try {
      return bindings.lw_print_pdf(printer.cast(), path.cast());
    } finally {
      malloc
        ..free(printer)
        ..free(path);
    }
  }

  static String _takeString(Pointer<Char> ptr) {
    try {
      return ptr.cast<Utf8>().toDartString();
    } finally {
      bindings.lw_free(ptr.cast());
    }
  }
}
