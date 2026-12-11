import 'dart:async';
import 'dart:convert';
import 'dart:math';

import '../config/app_config.dart';
import '../errors/app_error.dart';
import '../errors/error_codes.dart';
import '../network/services/device_service.dart';
import '../storage/credentials_store.dart';
import 'device_key.dart';

const _assertionLifetime = Duration(seconds: 60);

/// Renew this long before the server's expiry, so a token never expires in flight.
const _expiryMargin = Duration(seconds: 60);

/// Access token and `mercure_token` (spec §4.1): a JWT signed by the device key (`private_key_jwt`) is exchanged at
/// `/token`; both are cached until shortly before they expire. Concurrent callers share one request.
class TokenProvider {
  TokenProvider(this._service, this._key, this._store, AppConfig config, {DateTime Function()? now, Random? random})
    : _audience = '${config.serverApiUrl}/token',
      _now = now ?? DateTime.now,
      _random = random ?? Random.secure();

  final DeviceService _service;
  final DeviceKey _key;
  final CredentialsStore _store;
  final String _audience;
  final DateTime Function() _now;
  final Random _random;
  final _revocations = StreamController<void>.broadcast();

  _Tokens? _tokens;
  Future<_Tokens>? _pending;

  /// Fires when Leaneo reports the device unpaired (`DEVICE_REVOKED`).
  Stream<void> get revocations => _revocations.stream;

  Future<String> accessToken() async => (await _current()).accessToken;

  Future<String> mercureToken() async => (await _current()).mercureToken;

  /// Drops the cached tokens, e.g. after the server refused the access token.
  void invalidate() => _tokens = null;

  void reportRevoked() {
    invalidate();
    _revocations.add(null);
  }

  Future<void> dispose() => _revocations.close();

  Future<_Tokens> _current() {
    if (_tokens case final tokens? when _now().isBefore(tokens.renewAt)) return Future.value(tokens);
    return _pending ??= _request().whenComplete(() => _pending = null);
  }

  Future<_Tokens> _request() async {
    final credentials = await _store.load();
    if (credentials == null) throw const AppError(ErrorCode.deviceRevoked);
    final Map<String, Object?> response;
    try {
      response = await _service.requestToken(
        connectId: credentials.connectId,
        clientAssertion: await _assertion(credentials.connectId),
      );
    } on AppError catch (error) {
      if (error.code == ErrorCode.deviceRevoked) reportRevoked();
      rethrow;
    }
    return _tokens = switch (response) {
      {
        'access_token': final String accessToken,
        'expires_in': final int expiresIn,
        'mercure_token': final String mercureToken,
      } =>
        _Tokens(accessToken, mercureToken, _now().add(Duration(seconds: expiresIn) - _expiryMargin)),
      _ => throw const AppError(ErrorCode.serverError),
    };
  }

  Future<String> _assertion(String connectId) async {
    final issuedAt = _now().millisecondsSinceEpoch ~/ 1000;
    final signingInput = [
      _base64Json({'alg': 'ES256', 'typ': 'JWT'}),
      _base64Json({
        'iss': connectId,
        'sub': connectId,
        'aud': _audience,
        'iat': issuedAt,
        'exp': issuedAt + _assertionLifetime.inSeconds,
        'jti': _base64Url(List.generate(16, (_) => _random.nextInt(256))),
      }),
    ].join('.');
    return '$signingInput.${await _key.sign(signingInput)}';
  }
}

String _base64Json(Map<String, Object?> json) => _base64Url(utf8.encode(jsonEncode(json)));

String _base64Url(List<int> bytes) => base64Url.encode(bytes).replaceAll('=', '');

class _Tokens {
  const _Tokens(this.accessToken, this.mercureToken, this.renewAt);

  final String accessToken;
  final String mercureToken;
  final DateTime renewAt;
}
