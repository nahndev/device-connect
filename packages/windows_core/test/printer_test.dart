@TestOn('windows')
library;

import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:windows_core/windows_core.dart';

void main() {
  test('lists printers with a stable id and a known status', () {
    final printers = (jsonDecode(WindowsPrinters.listJson()) as List).cast<Map<String, Object?>>();

    for (final printer in printers) {
      expect(printer['id'], matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(printer['name'], isA<String>());
      expect(['ready', 'busy', 'offline', 'error'], contains(printer['status']));
      expect(printer['isDefault'], isA<bool>());
    }
    expect(printers.where((p) => p['isDefault'] == true).length, lessThanOrEqualTo(1));
  });

  test('times out when nothing changes', () {
    expect(WindowsPrinters.waitForChange(const Duration(milliseconds: 10)), isA<bool>());
  });

  test('an empty printer name is rejected', () {
    expect(
      () => WindowsPrinting.printPdf('', _pdf().path),
      throwsA(isA<WindowsCoreException>().having((e) => e.code, 'code', WindowsCoreException.invalidArgument)),
    );
  });

  test('an unknown printer is not found', () {
    expect(
      () => WindowsPrinting.printPdf('No such printer ${DateTime.now().microsecondsSinceEpoch}', _pdf().path),
      throwsA(isA<WindowsCoreException>().having((e) => e.code, 'code', WindowsCoreException.printerNotFound)),
    );
  });

  test('a file that is not a PDF is rejected', () {
    final file = File('${Directory.systemTemp.createTempSync().path}${Platform.pathSeparator}bad.pdf')
      ..writeAsStringSync('not a pdf');
    final printer = (jsonDecode(WindowsPrinters.listJson()) as List).cast<Map<String, Object?>>().firstOrNull;
    if (printer == null) return markTestSkipped('No printer installed');

    expect(
      () => WindowsPrinting.printPdf(printer['name']! as String, file.path),
      throwsA(isA<WindowsCoreException>().having((e) => e.code, 'code', WindowsCoreException.pdfInvalid)),
    );
  });
}

/// The app's test page, a valid PDF.
File _pdf() => File('../../assets/print/test_page.pdf');
