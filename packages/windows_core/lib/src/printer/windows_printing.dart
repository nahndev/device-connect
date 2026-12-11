import '../bindings_generated.dart' as bindings;
import '../common/native_strings.dart';

/// Silent printing (`native/WindowsCore/Printer`). Blocks: call it off the UI isolate.
abstract final class WindowsPrinting {
  /// Returns 0 on success, otherwise an error code.
  static int printPdf(String printerName, String pdfPath) =>
      withNativeStrings([printerName, pdfPath], (p) => bindings.wc_print_pdf(p[0], p[1]));

  /// Prints a sample test page to [printerName]. Returns 0 on success, otherwise an error code.
  static int printTestPage(String printerName) =>
      withNativeStrings([printerName], (p) => bindings.wc_print_test_page(p[0]));
}
