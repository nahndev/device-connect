@TestOn('windows')
library;

import 'package:test/test.dart';
import 'package:windows_core/windows_core.dart';

void main() {
  test('round-trips UTF-8 text', () {
    const text = '{"connectId":"c-1","siteName":"Hà Nội"}';
    final protected = WindowsProtection.protect(text);

    expect(protected, isNot(contains('c-1')));
    expect(WindowsProtection.unprotect(protected), text);
  });

  test('rejects input that is not base64', () {
    expect(
      () => WindowsProtection.unprotect('not base64!'),
      throwsA(isA<WindowsCoreException>().having((e) => e.code, 'code', WindowsCoreException.invalidArgument)),
    );
  });

  test('rejects data that was not protected', () {
    expect(
      () => WindowsProtection.unprotect('AAAA'),
      throwsA(isA<WindowsCoreException>().having((e) => e.code, 'code', WindowsCoreException.protectionFailed)),
    );
  });
}
