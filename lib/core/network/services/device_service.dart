import 'package:dio/dio.dart';

import '../../errors/error_codes.dart';
import '../api_client.dart';

/// Device lifecycle API (spec §4.1): pairing, access token, unpairing.
class DeviceService {
  const DeviceService(this._api);

  final ApiClient _api;

  static const _jwtBearerAssertion = 'urn:ietf:params:oauth:client-assertion-type:jwt-bearer';
  static const _pairErrors = {
    400: ErrorCode.invalidPairingCode,
    404: ErrorCode.invalidPairingCode,
    409: ErrorCode.invalidPairingCode,
    410: ErrorCode.invalidPairingCode,
    429: ErrorCode.pairingRateLimited,
  };

  /// [request] holds `{code}` or `{authorizationCode, codeVerifier, redirectUri}`, plus `publicKey` and `device`.
  /// Returns `{connectId, connectName, customerName, siteName, pairedAt}`.
  Future<Map<String, Object?>> pair(Map<String, Object?> request) =>
      _api.post<Map<String, Object?>>('/pair', data: request, errors: _pairErrors, isPublic: true);

  /// OAuth 2.0 client credentials with a JWT signed by the device key (`private_key_jwt`, RFC 7523), sent as a form.
  /// Returns `{access_token, token_type, expires_in, mercure_token}`; `mercure_token` subscribes to the Mercure hub.
  Future<Map<String, Object?>> requestToken({required String connectId, required String clientAssertion}) =>
      _api.post<Map<String, Object?>>(
        '/token',
        data: {
          'grant_type': 'client_credentials',
          'client_id': connectId,
          'client_assertion_type': _jwtBearerAssertion,
          'client_assertion': clientAssertion,
        },
        options: Options(contentType: Headers.formUrlEncodedContentType),
        isPublic: true,
      );

  Future<void> unpair() => _api.post<void>('/unpair');
}
