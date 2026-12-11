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
      _api.post<Map<String, Object?>>('/pair', data: request, errors: _pairErrors);

  /// Exchanges a JWT signed with the device key (`private_key_jwt`) for `{access_token, token_type, expires_in}`.
  Future<Map<String, Object?>> requestToken({required String connectId, required String clientAssertion}) =>
      _api.post<Map<String, Object?>>(
        '/token',
        data: {
          'connectId': connectId,
          'client_assertion_type': _jwtBearerAssertion,
          'client_assertion': clientAssertion,
        },
      );

  Future<void> unpair() => _api.post<void>('/unpair');
}
