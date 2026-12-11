import '../bindings_generated.dart' as bindings;
import '../common/native_strings.dart';

/// DPAPI for the current Windows user (`native/WindowsCore/Protection`). Throws `WindowsCoreException`.
abstract final class WindowsProtection {
  /// Base64 ciphertext of [plainText].
  static String protect(String plainText) =>
      withNativeStrings([plainText], (p) => takeNativeOutString((out) => bindings.wc_protect(p[0], out)));

  /// Text protected by [protect] for the same Windows user.
  static String unprotect(String protectedBase64) =>
      withNativeStrings([protectedBase64], (p) => takeNativeOutString((out) => bindings.wc_unprotect(p[0], out)));
}
