import 'error_codes.dart';

class AppError implements Exception {
  const AppError(this.code, [this.cause]);

  /// One of [ErrorCode].
  final String code;
  final Object? cause;

  @override
  String toString() => 'AppError($code)';
}
