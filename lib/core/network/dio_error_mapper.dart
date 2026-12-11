import 'package:dio/dio.dart';

import '../errors/app_error.dart';
import '../errors/error_codes.dart';

const _proxyAuthenticationRequired = 407;
const _firstServerErrorStatus = 500;

/// Maps a Dio failure to [AppError] (network, proxy, server); shared by `ApiClient` and `MercureClient`.
AppError appErrorFromDio(DioException error) {
  if (error.error case final AppError appError) return appError;
  return AppError(switch (error.type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout ||
    DioExceptionType.transformTimeout ||
    DioExceptionType.connectionError => ErrorCode.noNetwork,
    DioExceptionType.badCertificate => ErrorCode.proxyBlocked,
    DioExceptionType.badResponse => _mapErrorResponse(error.response),
    DioExceptionType.cancel => ErrorCode.unknown,
    DioExceptionType.unknown => ErrorCode.invalidServerUrl,
  }, error);
}

/// Reads the `{error}` field of the API error body, then the status.
String _mapErrorResponse(Response<Object?>? response) {
  final status = response?.statusCode ?? 0;
  if (response?.data case {'error': ErrorCode.deviceRevoked}) return ErrorCode.deviceRevoked;
  if (status == _proxyAuthenticationRequired) return ErrorCode.proxyBlocked;
  if (status >= _firstServerErrorStatus) return ErrorCode.serverError;
  return ErrorCode.unknown;
}
