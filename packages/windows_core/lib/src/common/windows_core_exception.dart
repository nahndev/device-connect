/// A native function returned an error code (see the Spec in README.md).
class WindowsCoreException implements Exception {
  const WindowsCoreException(this.code);

  static const notImplemented = -1;
  static const invalidArgument = -2;
  static const protectionFailed = -3;
  static const keyNotFound = -4;
  static const keyFailed = -5;
  static const printerNotFound = -6;
  static const pdfInvalid = -7;
  static const spoolerFailed = -8;
  static const notPackaged = -9;
  static const startupFailed = -10;

  final int code;

  @override
  String toString() => 'WindowsCoreException($code)';
}
