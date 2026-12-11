import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:device_connect/core/errors/app_error.dart';
import 'package:device_connect/core/errors/error_codes.dart';
import 'package:device_connect/features/diagnostics/data/diagnostics_repository_impl.dart';

import '../../fake_http_adapter.dart';

DiagnosticsRepositoryImpl _repository(ResponseBody Function(RequestOptions options) respond) =>
    DiagnosticsRepositoryImpl(fakeApiClient(FakeHttpAdapter(respond)));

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
