import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';

import '../../config/app_config.dart';
import '../../errors/app_error.dart';
import '../../errors/error_codes.dart';
import '../dio_error_mapper.dart';
import 'mercure_event.dart';
import 'sse_parser.dart';

const _connectTimeout = Duration(seconds: 30);

/// No byte for this long, heartbeats included, means a dead connection. The hub heartbeat must be shorter.
const _idleTimeout = Duration(seconds: 90);

/// Subscribes to the Mercure hub (`MERCURE_HUB_URL`, spec §4.2). Not REST, so a Dio of its own instead of
/// `ApiClient`. Throws [AppError]; a hub refusing the token gives [ErrorCode.unauthorized].
class MercureClient {
  MercureClient(AppConfig config, {HttpClientAdapter? httpClientAdapter})
    : _dio = Dio(BaseOptions(baseUrl: config.mercureHubUrl, connectTimeout: _connectTimeout)) {
    if (httpClientAdapter != null) _dio.httpClientAdapter = httpClientAdapter;
  }

  final Dio _dio;

  /// Completes once the hub accepted the subscription; the stream then runs until the hub or [cancelToken] closes
  /// it. With [lastEventId] the hub first replays the events missed since then.
  Future<Stream<MercureEvent>> subscribe({
    required String topic,
    required String token,
    String? lastEventId,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<ResponseBody>(
        '',
        queryParameters: {'topic': topic},
        cancelToken: cancelToken,
        options: Options(
          responseType: ResponseType.stream,
          headers: {
            HttpHeaders.authorizationHeader: 'Bearer $token',
            HttpHeaders.acceptHeader: 'text/event-stream',
            if (lastEventId != null && lastEventId.isNotEmpty) 'Last-Event-ID': lastEventId,
          },
        ),
      );
      return response.data!.stream
          .timeout(
            _idleTimeout,
            onTimeout: (sink) => sink
              ..addError(const AppError(ErrorCode.noNetwork))
              ..close(),
          )
          .cast<List<int>>()
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .transform(const SseParser());
    } on DioException catch (error) {
      if (error.response?.statusCode case HttpStatus.unauthorized || HttpStatus.forbidden) {
        throw AppError(ErrorCode.unauthorized, error);
      }
      throw appErrorFromDio(error);
    }
  }
}
