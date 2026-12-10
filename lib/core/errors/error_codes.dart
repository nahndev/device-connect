/// Error codes shown to the user (spec §4.3 `ERROR_CODES`, A6 diagnostics).
abstract final class ErrorCode {
  static const noNetwork = 'NO_NETWORK';
  static const proxyBlocked = 'PROXY_BLOCKED';
  static const invalidServerUrl = 'INVALID_SERVER_URL';
  static const invalidPairingCode = 'INVALID_PAIRING_CODE';
  static const deviceRevoked = 'DEVICE_REVOKED';
  static const printersUnavailable = 'PRINTERS_UNAVAILABLE';
  static const unknown = 'UNKNOWN';
}
