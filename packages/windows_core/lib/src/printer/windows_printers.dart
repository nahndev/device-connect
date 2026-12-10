import '../bindings_generated.dart' as bindings;
import '../common/native_strings.dart';

/// Printers installed in Windows (`native/WindowsCore/Printer`).
abstract final class WindowsPrinters {
  /// Printers as a JSON array.
  static String listJson() => takeNativeString(bindings.wc_list_printers());
}
