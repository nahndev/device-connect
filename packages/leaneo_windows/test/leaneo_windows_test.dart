@TestOn('windows')
library;

import 'package:leaneo_windows/leaneo_windows.dart';
import 'package:test/test.dart';

void main() {
  test('returns the library version', () {
    expect(LeaneoWindows.version(), isNotEmpty);
  });

  test('lists printers as a JSON array', () {
    expect(LeaneoWindows.listPrintersJson(), startsWith('['));
  });
}
