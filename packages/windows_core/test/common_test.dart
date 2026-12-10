@TestOn('windows')
library;

import 'package:test/test.dart';
import 'package:windows_core/windows_core.dart';

void main() {
  test('returns the library version', () {
    expect(WindowsLibrary.version(), isNotEmpty);
  });
}
