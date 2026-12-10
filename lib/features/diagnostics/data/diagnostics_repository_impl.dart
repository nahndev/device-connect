import 'package:dio/dio.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/errors/error_codes.dart';
import '../domain/diagnostics_repository.dart';

class DiagnosticsRepositoryImpl implements DiagnosticsRepository {
  const DiagnosticsRepositoryImpl(this._dio);

  final Dio _dio;

  static const _proxyAuthenticationRequired = 407;

  @override
  Future<void> checkConnection() async {
    final Response<void> response;
    try {
      response = await _dio.head<void>('', options: Options(validateStatus: (_) => true));
    } on DioException catch (error) {
      throw AppError(switch (error.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout ||
        DioExceptionType.transformTimeout ||
        DioExceptionType.connectionError => ErrorCode.noNetwork,
        DioExceptionType.badCertificate => ErrorCode.proxyBlocked,
        DioExceptionType.badResponse ||
        DioExceptionType.cancel ||
        DioExceptionType.unknown => ErrorCode.invalidServerUrl,
      }, error);
    }
    if (response.statusCode == _proxyAuthenticationRequired) throw const AppError(ErrorCode.proxyBlocked);
  }
}
