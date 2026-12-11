import 'dart:io';

import '../../../core/auth/device_key.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/errors/error_codes.dart';
import '../../../core/network/services/device_service.dart';
import '../../../core/storage/credentials.dart';
import '../../../core/storage/credentials_store.dart';
import '../domain/pairing_repository.dart';
import 'oauth_flow.dart';

class PairingRepositoryImpl implements PairingRepository {
  PairingRepositoryImpl(
    this._service,
    this._key,
    this._store,
    this._oauthFlow, {
    required this.appVersion,
    String? deviceName,
    String? windowsVersion,
  }) : deviceName = deviceName ?? Platform.localHostname,
       windowsVersion = windowsVersion ?? Platform.operatingSystemVersion;

  final DeviceService _service;
  final DeviceKey _key;
  final CredentialsStore _store;
  final OAuthFlow _oauthFlow;
  final String appVersion;
  final String deviceName;
  final String windowsVersion;

  @override
  Future<Credentials> pairWithCode(String code) => _register({'code': code});

  @override
  Future<Credentials> pairWithBrowser() async {
    final authorization = await _oauthFlow.authorize();
    return _register({
      'authorizationCode': authorization.authorizationCode,
      'codeVerifier': authorization.codeVerifier,
      'redirectUri': authorization.redirectUri,
    });
  }

  @override
  void cancelBrowserPairing() => _oauthFlow.cancel();

  /// Stage 2 of §4.1, after either ticket: device key, then registration, then the credentials are saved.
  Future<Credentials> _register(Map<String, Object?> ticket) async {
    await _key.ensure();
    final response = await _service.pair({
      ...ticket,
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
