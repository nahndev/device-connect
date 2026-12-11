import 'package:flutter_test/flutter_test.dart';
import 'package:device_connect/core/errors/app_error.dart';
import 'package:device_connect/core/errors/error_codes.dart';
import 'package:device_connect/core/network/services/device_service.dart';
import 'package:device_connect/features/pairing/data/pairing_repository_impl.dart';

import '../../fake_http_adapter.dart';
import '../../fakes.dart';

Matcher _throwsCode(String code) => throwsA(isA<AppError>().having((e) => e.code, 'code', code));

void main() {
  late FakeDeviceKey key;
  late FakeCredentialsStore store;

  setUp(() {
    key = FakeDeviceKey();
    store = FakeCredentialsStore();
  });

  PairingRepositoryImpl repository(FakeHttpAdapter adapter) => PairingRepositoryImpl(
    DeviceService(fakeApiClient(adapter)),
    key,
    store,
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
}
