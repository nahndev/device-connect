@TestOn('windows')
library;

import 'dart:convert';

import 'package:test/test.dart';
import 'package:windows_core/windows_core.dart';

const _keyName = 'WindowsCoreTest.DeviceKey';

void main() {
  tearDown(() => WindowsKeys.delete(_keyName));

  test('creates the key once and exports its public JWK', () {
    final isHardware = WindowsKeys.ensure(_keyName);

    expect(WindowsKeys.ensure(_keyName), isHardware);
    final jwk = jsonDecode(WindowsKeys.publicJwk(_keyName)) as Map<String, Object?>;
    expect(jwk, containsPair('kty', 'EC'));
    expect(jwk, containsPair('crv', 'P-256'));
    expect(base64Url.decode(base64Url.normalize(jwk['x']! as String)), hasLength(32));
  });

  test('signs as base64url r||s', () {
    WindowsKeys.ensure(_keyName);

    final signature = WindowsKeys.sign(_keyName, 'header.payload');

    expect(signature, isNot(contains('=')));
    expect(base64Url.decode(base64Url.normalize(signature)), hasLength(64));
  });

  test('a deleted key is not found', () {
    WindowsKeys.ensure(_keyName);
    WindowsKeys.delete(_keyName);

    expect(
      () => WindowsKeys.sign(_keyName, 'x'),
      throwsA(isA<WindowsCoreException>().having((e) => e.code, 'code', WindowsCoreException.keyNotFound)),
    );
  });
}
