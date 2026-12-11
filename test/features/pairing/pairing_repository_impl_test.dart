import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:device_connect/core/errors/app_error.dart';
import 'package:device_connect/core/errors/error_codes.dart';
import 'package:device_connect/core/network/services/device_service.dart';
import 'package:device_connect/features/pairing/data/oauth_flow.dart';
import 'package:device_connect/features/pairing/data/pairing_repository_impl.dart';

import '../../fake_http_adapter.dart';
import '../../fakes.dart';
import '../../helpers.dart';

Matcher _throwsCode(String code) => throwsA(isA<AppError>().having((e) => e.code, 'code', code));

void main() {
  late FakeDeviceKey key;
  late FakeCredentialsStore store;

  setUp(() {
    key = FakeDeviceKey();
    store = FakeCredentialsStore();
  });

  late StreamController<Uri> links;

  setUp(() => links = StreamController<Uri>.broadcast());

  PairingRepositoryImpl repository(FakeHttpAdapter adapter) => PairingRepositoryImpl(
    DeviceService(fakeApiClient(adapter)),
    key,
    store,
    OAuthFlow(
      testConfig(),
      links: links.stream,
      launch: (url) async {
        // The browser comes back with a code for the state it was given.
        scheduleMicrotask(
          () => links.add(Uri.parse('leaneo-connect:/auth?code=auth-1&state=${url.queryParameters['state']}')),
        );
        return true;
      },
    ),
    appVersion: '0.1.0',
    deviceName: 'PC-ACCUEIL',
    windowsVersion: 'Windows 11',
  );

  test('sends the code, public key and device info, then saves the credentials', () async {
    final adapter = FakeHttpAdapter((_) => jsonBody({...testCredentials.toJson(), 'pairedAt': '2026-12-11'}, 201));

    final credentials = await repository(adapter).pairWithCode('ABCDEF123');

    expect(credentials, testCredentials);
    expect(store.credentials, testCredentials);
    expect(key.isCreated, isTrue);
    expect(adapter.requests.single.data, {
      'code': 'ABCDEF123',
      'publicKey': {'kty': 'EC', 'crv': 'P-256', 'x': 'x', 'y': 'y'},
      'device': {'name': 'PC-ACCUEIL', 'windowsVersion': 'Windows 11', 'appVersion': '0.1.0'},
    });
  });

  test('keeps the server error and saves nothing', () async {
    final adapter = FakeHttpAdapter((_) => jsonBody({'error': 'PAIRING_CODE_EXPIRED'}, 410));

    await expectLater(repository(adapter).pairWithCode('ABCDEF123'), _throwsCode(ErrorCode.invalidPairingCode));
    expect(store.credentials, isNull);
  });

  test('rejects an incomplete response', () async {
    final adapter = FakeHttpAdapter((_) => jsonBody({'connectId': 'c-1'}, 201));

    await expectLater(repository(adapter).pairWithCode('ABCDEF123'), _throwsCode(ErrorCode.serverError));
    expect(store.credentials, isNull);
  });

  test('stops when the device key cannot be created', () async {
    key.error = const AppError(ErrorCode.deviceKeyFailed);
    final adapter = FakeHttpAdapter((_) => jsonBody({}, 201));

    await expectLater(repository(adapter).pairWithCode('ABCDEF123'), _throwsCode(ErrorCode.deviceKeyFailed));
    expect(adapter.requests, isEmpty);
  });

  test('pairs through the browser with the authorization code and PKCE verifier', () async {
    final adapter = FakeHttpAdapter((_) => jsonBody({...testCredentials.toJson(), 'pairedAt': '2026-12-11'}, 201));

    expect(await repository(adapter).pairWithBrowser(), testCredentials);

    final data = adapter.requests.single.data as Map<String, Object?>;
    expect(data['authorizationCode'], 'auth-1');
    expect(data['redirectUri'], 'leaneo-connect:/auth');
    expect(data['codeVerifier'], isA<String>().having((v) => v.length, 'length', 43));
    expect(data, contains('publicKey'));
    expect(data, isNot(contains('code')));
    expect(store.credentials, testCredentials);
  });
}
