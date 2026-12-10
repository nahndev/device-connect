import '../bindings_generated.dart' as bindings;
import 'native_strings.dart';

abstract final class WindowsLibrary {
  /// Library version, e.g. `0.1.0`.
  static String version() => takeNativeString(bindings.wc_version());
}
