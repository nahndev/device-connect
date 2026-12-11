import 'package:dio/dio.dart';

import '../auth/token_provider.dart';
import '../config/app_config.dart';
import '../errors/app_error.dart';
import '../errors/error_codes.dart';
import 'auth_interceptor.dart';

/// Version of the job and status data format agreed with the server.
const _apiDataVersion = '1';
const _timeout = Duration(seconds: 30);
const _proxyAuthenticationRequired = 407;
const _firstServerErrorStatus = 500;

/// REST client for the server API under `SERVER_API_URL`. Every call throws [AppError] only: network and generic
/// errors are mapped here, endpoint-specific statuses through `errors` (status → [ErrorCode]).
/// Calls carry the access token once [authenticate] is called, except those marked `isPublic`.
class ApiClient {
  ApiClient(AppConfig config, {HttpClientAdapter? httpClientAdapter})
    : _dio = Dio(
        BaseOptions(
          baseUrl: config.serverApiUrl,
          connectTimeout: _timeout,
          receiveTimeout: _timeout,
          headers: {'X-Api-Data-Version': _apiDataVersion},
        ),
      ) {
    if (httpClientAdapter != null) _dio.httpClientAdapter = httpClientAdapter;
  }

  final Dio _dio;

  /// Separate from the constructor because [TokenProvider] itself calls `/token` through this client.
  void authenticate(TokenProvider tokens) => _dio.interceptors.add(AuthInterceptor(tokens, _dio));

  /// Like `Dio.get`, but returns the body as [T] (`void` to ignore it, `Map<String, Object?>` for a JSON object).
  Future<T> get<T>(
    String path, {
    Map<String, Object?>? queryParameters,
    Options? options,
    Map<int, String> errors = const {},
    bool isPublic = false,
  }) => _send(
    () => _dio.get<Object?>(
      path,
      queryParameters: queryParameters,
      options: _options(options, isPublic: isPublic),
    ),
    errors,
  ).then(_body<T>);

  /// Like `Dio.post`, but returns the body as [T] (`void` to ignore it, `Map<String, Object?>` for a JSON object).
  Future<T> post<T>(
    String path, {
    Object? data,
    Options? options,
    Map<int, String> errors = const {},
    bool isPublic = false,
  }) => _send(
    () => _dio.post<Object?>(
      path,
      data: data,
      options: _options(options, isPublic: isPublic),
    ),
    errors,
  ).then(_body<T>);

  /// HEAD accepting any HTTP status; returns the status. Network errors still throw.
  Future<int> head(String path) async {
    final options = Options(validateStatus: (_) => true, extra: {AuthInterceptor.isPublicKey: true});
    final response = await _send(() => _dio.head<Object?>(path, options: options), {});
    return response.statusCode ?? 0;
  }

  Future<Response<Object?>> _send(Future<Response<Object?>> Function() request, Map<int, String> errors) async {
    try {
      return await request();
    } on DioException catch (error) {
      if (error.error case final AppError appError) throw appError;
      if (errors[error.response?.statusCode] case final code?) throw AppError(code, error);
      throw _mapDioError(error);
    }
  }
}

Options? _options(Options? options, {required bool isPublic}) {
  if (!isPublic) return options;
  final result = options ?? Options();
  return result.copyWith(extra: {...?result.extra, AuthInterceptor.isPublicKey: true});
}

/// A body that is not of the expected type is a server error.
T _body<T>(Response<Object?> response) => switch (response.data) {
  final T body => body,
  _ => throw const AppError(ErrorCode.serverError),
};

AppError _mapDioError(DioException error) => AppError(switch (error.type) {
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

/// Reads the `{error}` field of the API error body, then the status.
String _mapErrorResponse(Response<Object?>? response) {
  final status = response?.statusCode ?? 0;
  if (response?.data case {'error': ErrorCode.deviceRevoked}) return ErrorCode.deviceRevoked;
  if (status == _proxyAuthenticationRequired) return ErrorCode.proxyBlocked;
  if (status >= _firstServerErrorStatus) return ErrorCode.serverError;
  return ErrorCode.unknown;
}
