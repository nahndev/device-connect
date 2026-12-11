@TestOn('windows')
library;

import 'package:test/test.dart';
import 'package:windows_core/windows_core.dart';

void main() {
  test('needs package identity', () {
    expect(
      () => WindowsStartupTask.state('LeaneoConnect'),
      throwsA(isA<WindowsCoreException>().having((e) => e.code, 'code', WindowsCoreException.notPackaged)),
    );
  });

  test('rejects an empty task id', () {
    expect(
      () => WindowsStartupTask.state(''),
      throwsA(isA<WindowsCoreException>().having((e) => e.code, 'code', WindowsCoreException.invalidArgument)),
    );
  });
}
