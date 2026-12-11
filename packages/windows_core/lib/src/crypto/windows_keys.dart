import 'dart:ffi';

import 'package:ffi/ffi.dart';

import '../bindings_generated.dart' as bindings;
import '../common/native_strings.dart';

/// Non-exportable ECDSA P-256 device key in CNG, in the TPM when available (`native/WindowsCore/Crypto`).
/// [keyName] is chosen by the app. Creating a TPM key may take seconds: call off the UI isolate.
/// Throws `WindowsCoreException` (`keyNotFound` when the key was not created).
abstract final class WindowsKeys {
  /// Creates the key if missing; returns true when it is in the TPM.
  static bool ensure(String keyName) {
    final isHardware = calloc<Int32>();
    try {
      withNativeStrings([keyName], (p) => checkNativeCode(bindings.wc_key_ensure(p[0], isHardware)));
      return isHardware.value == 1;
    } finally {
      calloc.free(isHardware);
    }
  }

  /// Public key as a JWK JSON object: `{"kty":"EC","crv":"P-256","x":...,"y":...}`.
  static String publicJwk(String keyName) =>
      withNativeStrings([keyName], (p) => takeNativeOutString((out) => bindings.wc_key_public_jwk(p[0], out)));

  /// ES256 signature of [data] (e.g. a JWS signing input) as base64url of r||s.
  static String sign(String keyName, String data) =>
      withNativeStrings([keyName, data], (p) => takeNativeOutString((out) => bindings.wc_key_sign(p[0], p[1], out)));

  /// Deletes the key; does nothing when it does not exist.
  static void delete(String keyName) =>
      withNativeStrings([keyName], (p) => checkNativeCode(bindings.wc_key_delete(p[0])));
}
