@TestOn('windows')
library;

import 'package:test/test.dart';
import 'package:windows_core/windows_core.dart';

void main() {
  test('lists printers as a JSON array', () {
    expect(WindowsPrinters.listJson(), startsWith('['));
  });

  test('rejects an empty printer name', () {
    expect(WindowsPrinting.printTestPage(''), WindowsCoreException.invalidArgument);
  });

  test('reports an unknown printer', () {
    expect(WindowsPrinting.printTestPage('WindowsCoreTest.NoSuchPrinter'), WindowsCoreException.printerNotFound);
  });
}
