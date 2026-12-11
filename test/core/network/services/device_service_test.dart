import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:device_connect/core/errors/app_error.dart';
import 'package:device_connect/core/errors/error_codes.dart';
import 'package:device_connect/core/network/services/device_service.dart';

import '../../../fake_http_adapter.dart';

Matcher _throwsCode(String code) => throwsA(isA<AppError>().having((e) => e.code, 'code', code));

void main() {
  test('pairs under the API prefix and returns the Connect', () async {
    final adapter = FakeHttpAdapter((_) => jsonBody({'connectId': 'c-1'}, 201));

    final result = await DeviceService(fakeApiClient(adapter)).pair({'code': 'ABCDEF123'});

    expect(result, {'connectId': 'c-1'});
    expect(adapter.requests.single.uri.toString(), 'https://leaneo.test/api/connect/pair');
    expect(adapter.requests.single.data, {'code': 'ABCDEF123'});
  });

  test('maps a wrong or used pairing code', () {
    for (final status in [400, 404, 409, 410]) {
      final service = DeviceService(fakeApiClient(FakeHttpAdapter((_) => jsonBody({'error': 'X'}, status))));
      expect(service.pair({}), _throwsCode(ErrorCode.invalidPairingCode));
    }
  });

  test('maps too many pairing attempts', () {
    final service = DeviceService(fakeApiClient(FakeHttpAdapter((_) => jsonBody({'error': 'X'}, 429))));
    expect(service.pair({}), _throwsCode(ErrorCode.pairingRateLimited));
  });

  test('requests a token as an OAuth form with a JWT bearer assertion', () async {
    final adapter = FakeHttpAdapter((_) => jsonBody({'access_token': 't', 'expires_in': 900, 'mercure_token': 'm'}));

    await DeviceService(fakeApiClient(adapter)).requestToken(connectId: 'c-1', clientAssertion: 'jwt');

    final request = adapter.requests.single;
    expect(request.path, '/token');
    expect(request.contentType, Headers.formUrlEncodedContentType);
    expect(request.data, {
      'grant_type': 'client_credentials',
      'client_id': 'c-1',
      'client_assertion_type': 'urn:ietf:params:oauth:client-assertion-type:jwt-bearer',
      'client_assertion': 'jwt',
    });
  });

  test('a revoked device cannot get a token', () {
    final service = DeviceService(
      fakeApiClient(FakeHttpAdapter((_) => jsonBody({'error': 'DEVICE_REVOKED', 'message': 'x'}, 401))),
    );
    expect(service.requestToken(connectId: 'c-1', clientAssertion: 'jwt'), _throwsCode(ErrorCode.deviceRevoked));
  });

  test('unpairs', () async {
    final adapter = FakeHttpAdapter((_) => jsonBody(null, 204));

    await DeviceService(fakeApiClient(adapter)).unpair();

    expect(adapter.requests.single.method, 'POST');
    expect(adapter.requests.single.path, '/unpair');
  });
}
