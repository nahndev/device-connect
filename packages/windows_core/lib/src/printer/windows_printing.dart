import '../bindings_generated.dart' as bindings;
import '../common/native_strings.dart';

/// Silent printing (`native/WindowsCore/Printer`). Blocks: call it off the UI isolate. Throws `WindowsCoreException`.
abstract final class WindowsPrinting {
  /// Prints a PDF with the printer's default settings, each page fitted to the printable area.
  static void printPdf(String printerName, String pdfPath) =>
      withNativeStrings([printerName, pdfPath], (p) => checkNativeCode(bindings.wc_print_pdf(p[0], p[1])));
}
