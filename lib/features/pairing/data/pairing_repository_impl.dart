import 'dart:io';

import '../../../core/auth/device_key.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/errors/error_codes.dart';
import '../../../core/network/services/device_service.dart';
import '../../../core/storage/credentials.dart';
import '../../../core/storage/credentials_store.dart';
import '../domain/pairing_repository.dart';

class PairingRepositoryImpl implements PairingRepository {
  PairingRepositoryImpl(
    this._service,
    this._key,
    this._store, {
    required this.appVersion,
    String? deviceName,
    String? windowsVersion,
  }) : deviceName = deviceName ?? Platform.localHostname,
       windowsVersion = windowsVersion ?? Platform.operatingSystemVersion;

  final DeviceService _service;
  final DeviceKey _key;
  final CredentialsStore _store;
  final String appVersion;
  final String deviceName;
  final String windowsVersion;

  @override
  Future<Credentials> pairWithCode(String code) async {
    await _key.ensure();
    final response = await _service.pair({
      'code': code,
      'publicKey': await _key.publicJwk(),
      'device': {'name': deviceName, 'windowsVersion': windowsVersion, 'appVersion': appVersion},
    });
    final Credentials credentials;
    try {
      credentials = Credentials.fromJson(response);
    } on FormatException catch (error) {
      throw AppError(ErrorCode.serverError, error);
    }
    await _store.save(credentials);
    return credentials;
  }
}
