import 'dart:isolate';

import 'package:windows_core/windows_core.dart';

import '../errors/app_error.dart';
import '../errors/error_codes.dart';
import 'data_protector.dart';

/// [DataProtector] backed by Windows DPAPI (`windows_core`), run off the UI isolate.
class DpapiDataProtector implements DataProtector {
  const DpapiDataProtector();

  @override
  Future<String> protect(String plainText) => _run(() => WindowsProtection.protect(plainText));

  @override
  Future<String> unprotect(String protectedText) => _run(() => WindowsProtection.unprotect(protectedText));

  Future<String> _run(String Function() call) async {
    try {
      return await Isolate.run(call);
    } on WindowsCoreException catch (error) {
      throw AppError(ErrorCode.storageFailed, error);
    }
  }
}
