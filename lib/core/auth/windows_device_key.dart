import 'dart:convert';
import 'dart:isolate';

import 'package:windows_core/windows_core.dart';

import '../errors/app_error.dart';
import '../errors/error_codes.dart';
import 'device_key.dart';

/// [DeviceKey] in CNG (TPM when available) through `windows_core`, run off the UI isolate.
class WindowsDeviceKey implements DeviceKey {
  const WindowsDeviceKey();

  static const _keyName = 'LeaneoConnectDeviceKey';

  @override
  Future<void> ensure() => _run(() => WindowsKeys.ensure(_keyName));

  @override
  Future<Map<String, Object?>> publicJwk() async =>
      jsonDecode(await _run(() => WindowsKeys.publicJwk(_keyName))) as Map<String, Object?>;

  @override
  Future<String> sign(String data) => _run(() => WindowsKeys.sign(_keyName, data));

  @override
  Future<void> delete() => _run(() => WindowsKeys.delete(_keyName));

  Future<T> _run<T>(T Function() call) async {
    try {
      return await Isolate.run(call);
    } on WindowsCoreException catch (error) {
      throw AppError(ErrorCode.deviceKeyFailed, error);
    }
  }
}
