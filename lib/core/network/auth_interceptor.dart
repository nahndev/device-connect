import 'dart:io';

import 'package:dio/dio.dart';

import '../auth/token_provider.dart';
import '../errors/app_error.dart';
import '../errors/error_codes.dart';

/// Adds the Bearer access token; on 401 renews it and retries once. Reports `DEVICE_REVOKED` to [TokenProvider].
/// Not a `QueuedInterceptor`: the `/token` call goes through the same Dio and would wait behind its caller.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._tokens, this._dio);

  /// Set by `ApiClient` on calls that need no token (`/pair`, `/token`).
  static const isPublicKey = 'isPublic';
  static const _isRetryKey = 'isRetry';

  final TokenProvider _tokens;
  final Dio _dio;

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    if (options.extra[isPublicKey] == true) return handler.next(options);
    try {
      options.headers[HttpHeaders.authorizationHeader] = 'Bearer ${await _tokens.accessToken()}';
      handler.next(options);
    } on AppError catch (error) {
      handler.reject(DioException(requestOptions: options, error: error));
    }
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final options = err.requestOptions;
    if (err.response?.statusCode != HttpStatus.unauthorized || options.extra[isPublicKey] == true) {
      return handler.next(err);
    }
    if (err.response?.data case {'error': ErrorCode.deviceRevoked}) {
      _tokens.reportRevoked();
      return handler.next(err);
    }
    if (options.extra[_isRetryKey] == true) return handler.next(err);
    _tokens.invalidate();
    try {
      options.extra[_isRetryKey] = true;
      handler.resolve(await _dio.fetch<Object?>(options));
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }
}
