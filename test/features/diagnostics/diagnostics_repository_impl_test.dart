import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leaneo_connect/core/errors/app_error.dart';
import 'package:leaneo_connect/core/errors/error_codes.dart';
import 'package:leaneo_connect/features/diagnostics/data/diagnostics_repository_impl.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.respond);

  final ResponseBody Function(RequestOptions options) respond;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => respond(options);

  @override
  void close({bool force = false}) {}
}

DiagnosticsRepositoryImpl _repository(ResponseBody Function(RequestOptions options) respond) =>
    DiagnosticsRepositoryImpl(Dio(BaseOptions(baseUrl: 'https://leaneo.test'))..httpClientAdapter = _Adapter(respond));

Matcher _throwsCode(String code) => throwsA(isA<AppError>().having((e) => e.code, 'code', code));

void main() {
  test('any server response means Leaneo is reachable', () async {
    await _repository((_) => ResponseBody.fromString('', 404)).checkConnection();
  });

  test('407 means the proxy blocks', () {
    expect(_repository((_) => ResponseBody.fromString('', 407)).checkConnection(), _throwsCode(ErrorCode.proxyBlocked));
  });

  test('connection errors mean no network', () {
    expect(
      _repository(
        (options) => throw DioException.connectionError(requestOptions: options, reason: 'offline'),
      ).checkConnection(),
      _throwsCode(ErrorCode.noNetwork),
    );
  });
}
