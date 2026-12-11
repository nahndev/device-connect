/// Error codes shown to the user (spec §4.3, A6 diagnostics).
abstract final class ErrorCode {
  static const noNetwork = 'NO_NETWORK';
  static const proxyBlocked = 'PROXY_BLOCKED';
  static const invalidServerUrl = 'INVALID_SERVER_URL';
  static const serverError = 'SERVER_ERROR';
  static const invalidPairingCode = 'INVALID_PAIRING_CODE';
  static const pairingRateLimited = 'PAIRING_RATE_LIMITED';
  static const browserPairingFailed = 'BROWSER_PAIRING_FAILED';
  static const pairingCancelled = 'PAIRING_CANCELLED';
  static const deviceRevoked = 'DEVICE_REVOKED';
  static const unauthorized = 'UNAUTHORIZED';
  static const printersUnavailable = 'PRINTERS_UNAVAILABLE';
  static const printerNotFound = 'PRINTER_NOT_FOUND';
  static const printerDisabled = 'PRINTER_DISABLED';
  static const downloadFailed = 'DOWNLOAD_FAILED';
  static const checksumMismatch = 'CHECKSUM_MISMATCH';
  static const printFailed = 'PRINT_FAILED';
  static const jobCancelled = 'JOB_CANCELLED';
  static const jobNotCancellable = 'JOB_NOT_CANCELLABLE';
  static const storageFailed = 'STORAGE_FAILED';
  static const deviceKeyFailed = 'DEVICE_KEY_FAILED';
  static const startupFailed = 'STARTUP_FAILED';
  static const notImplemented = 'NOT_IMPLEMENTED';
  static const unknown = 'UNKNOWN';
}
