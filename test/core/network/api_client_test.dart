import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:device_connect/core/errors/app_error.dart';
import 'package:device_connect/core/errors/error_codes.dart';

import '../../fake_http_adapter.dart';

Matcher _throwsCode(String code) => throwsA(isA<AppError>().having((e) => e.code, 'code', code));

void main() {
  test('calls under SERVER_API_URL with the data version header', () async {
    final adapter = FakeHttpAdapter((_) => jsonBody({'ok': true}));

    expect(await fakeApiClient(adapter).get<Map<String, Object?>>('/jobs', queryParameters: {'status': 'pending'}), {
      'ok': true,
    });
    expect(adapter.requests.single.uri.toString(), 'https://leaneo.test/api/connect/jobs?status=pending');
    expect(adapter.requests.single.headers['X-Api-Data-Version'], '1');
  });

  test('connection errors mean no network', () {
    final api = fakeApiClient(
      FakeHttpAdapter((options) => throw DioException.connectionError(requestOptions: options, reason: 'offline')),
    );
    expect(api.post<void>('/unpair'), _throwsCode(ErrorCode.noNetwork));
  });

  test('maps generic error responses', () {
    Future<void> respond(int status, [Object? body]) =>
        fakeApiClient(FakeHttpAdapter((_) => jsonBody(body, status))).post<void>('/x');

    expect(respond(407), _throwsCode(ErrorCode.proxyBlocked));
    expect(respond(503), _throwsCode(ErrorCode.serverError));
    expect(respond(401, {'error': 'DEVICE_REVOKED', 'message': 'x'}), _throwsCode(ErrorCode.deviceRevoked));
    expect(respond(400), _throwsCode(ErrorCode.unknown));
  });

  test('endpoint errors take precedence and keep the cause', () async {
    final api = fakeApiClient(FakeHttpAdapter((_) => jsonBody({'error': 'X'}, 429)));

    await expectLater(
      api.post<void>('/pair', errors: {429: ErrorCode.pairingRateLimited}),
      throwsA(
        isA<AppError>()
            .having((e) => e.code, 'code', ErrorCode.pairingRateLimited)
            .having((e) => e.cause, 'cause', isA<DioException>()),
      ),
    );
  });

  test('a body that is not a JSON object is a server error', () {
    final api = fakeApiClient(FakeHttpAdapter((_) => jsonBody([1, 2])));
    expect(api.get<Map<String, Object?>>('/jobs/1'), _throwsCode(ErrorCode.serverError));
  });

  test('head accepts any status', () async {
    final api = fakeApiClient(FakeHttpAdapter((_) => jsonBody(null, 404)));
    expect(await api.head(''), 404);
  });
}
