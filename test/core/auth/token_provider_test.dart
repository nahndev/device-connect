import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:device_connect/core/auth/token_provider.dart';
import 'package:device_connect/core/errors/app_error.dart';
import 'package:device_connect/core/errors/error_codes.dart';
import 'package:device_connect/core/network/services/device_service.dart';

import '../../fake_http_adapter.dart';
import '../../fakes.dart';
import '../../helpers.dart';

Matcher _throwsCode(String code) => throwsA(isA<AppError>().having((e) => e.code, 'code', code));

Map<String, Object?> _tokenBody([int count = 1]) => {
  'access_token': 'at-$count',
  'token_type': 'Bearer',
  'expires_in': 900,
  'mercure_token': 'mt-$count',
};

Map<String, Object?> _decodePart(String part) =>
    jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(part)))) as Map<String, Object?>;

void main() {
  var now = DateTime.utc(2026, 12, 11, 9);
  late FakeCredentialsStore store;

  setUp(() {
    now = DateTime.utc(2026, 12, 11, 9);
    store = FakeCredentialsStore(testCredentials);
  });

  TokenProvider provider(FakeHttpAdapter adapter) =>
      TokenProvider(DeviceService(fakeApiClient(adapter)), FakeDeviceKey(), store, testConfig(), now: () => now);

  test('exchanges a signed JWT for both tokens', () async {
    final adapter = FakeHttpAdapter((_) => jsonBody(_tokenBody()));
    final tokens = provider(adapter);

    expect(await tokens.accessToken(), 'at-1');
    expect(await tokens.mercureToken(), 'mt-1');

    final data = adapter.requests.single.data as Map<String, Object?>;
    expect(data['client_id'], testCredentials.connectId);
    final [header, payload, signature] = (data['client_assertion']! as String).split('.');
    expect(_decodePart(header), {'alg': 'ES256', 'typ': 'JWT'});
    final claims = _decodePart(payload);
    final issuedAt = now.millisecondsSinceEpoch ~/ 1000;
    expect(claims, containsPair('iss', testCredentials.connectId));
    expect(claims, containsPair('sub', testCredentials.connectId));
    expect(claims, containsPair('aud', 'https://leaneo.test/api/connect/token'));
    expect(claims, containsPair('iat', issuedAt));
    expect(claims, containsPair('exp', issuedAt + 60));
    expect(claims['jti'], isA<String>());
    expect(signature, 'sig');
  });

  test('caches until shortly before expiry, then renews', () async {
    var count = 0;
    final adapter = FakeHttpAdapter((_) => jsonBody(_tokenBody(++count)));
    final tokens = provider(adapter);

    expect(await tokens.accessToken(), 'at-1');
    now = now.add(const Duration(minutes: 13));
    expect(await tokens.accessToken(), 'at-1');
    now = now.add(const Duration(minutes: 1, seconds: 1));
    expect(await tokens.accessToken(), 'at-2');
    expect(adapter.requests, hasLength(2));
  });

  test('concurrent callers share one request', () async {
    final adapter = FakeHttpAdapter((_) => jsonBody(_tokenBody()));
    final tokens = provider(adapter);

    expect(await Future.wait([tokens.accessToken(), tokens.mercureToken()]), ['at-1', 'mt-1']);
    expect(adapter.requests, hasLength(1));
  });

  test('invalidate forces a new request', () async {
    var count = 0;
    final tokens = provider(FakeHttpAdapter((_) => jsonBody(_tokenBody(++count))));

    await tokens.accessToken();
    tokens.invalidate();

    expect(await tokens.accessToken(), 'at-2');
  });

  test('a revoked device fails and reports the revocation', () async {
    final tokens = provider(FakeHttpAdapter((_) => jsonBody({'error': 'DEVICE_REVOKED', 'message': 'x'}, 401)));
    final revocations = tokens.revocations.toList();

    await expectLater(tokens.accessToken(), _throwsCode(ErrorCode.deviceRevoked));
    await tokens.dispose();

    expect(await revocations, hasLength(1));
  });

  test('fails without credentials and does not call the server', () async {
    store.credentials = null;
    final adapter = FakeHttpAdapter((_) => jsonBody(_tokenBody()));

    await expectLater(provider(adapter).accessToken(), _throwsCode(ErrorCode.deviceRevoked));
    expect(adapter.requests, isEmpty);
  });

  test('an incomplete response is a server error', () {
    final tokens = provider(FakeHttpAdapter((_) => jsonBody({'access_token': 'at'})));
    expect(tokens.accessToken(), _throwsCode(ErrorCode.serverError));
  });

  test('the token request carries no Bearer', () async {
    final adapter = FakeHttpAdapter((_) => jsonBody(_tokenBody()));
    final api = fakeApiClient(adapter);
    final tokens = TokenProvider(DeviceService(api), FakeDeviceKey(), store, testConfig(), now: () => now);
    api.authenticate(tokens);

    await tokens.accessToken();

    expect(adapter.requests.single.headers['Authorization'], isNull);
  });
}
