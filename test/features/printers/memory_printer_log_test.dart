import 'package:flutter_test/flutter_test.dart';
import 'package:device_connect/features/printers/data/memory_printer_log.dart';
import 'package:device_connect/features/printers/domain/printer_log_entry.dart';
import 'package:device_connect/features/printers/printers_constants.dart';

PrinterLogEntry _entry(int second) =>
    PrinterLogEntry(time: DateTime(2026, 12, 11, 9, 0, second), kind: PrinterLogKind.testPage);

void main() {
  test('keeps entries per printer, newest first, then streams updates', () async {
    final log = MemoryPrinterLog()..add('p1', _entry(1));
    final updates = log.watch('p1').take(2).toList();

    log
      ..add('p2', _entry(2))
      ..add('p1', _entry(3));

    expect(await updates, [
      [_entry(1)],
      [_entry(3), _entry(1)],
    ]);
  });

  test('keeps at most maxPrinterLogLines entries', () async {
    final log = MemoryPrinterLog();
    for (var i = 0; i < maxPrinterLogLines + 5; i++) {
      log.add(
        'p1',
        PrinterLogEntry(
          time: DateTime(2026).add(Duration(seconds: i)),
          kind: PrinterLogKind.job,
        ),
      );
    }

    final entries = await log.watch('p1').first;
    expect(entries, hasLength(maxPrinterLogLines));
    expect(entries.first.time, DateTime(2026).add(const Duration(seconds: maxPrinterLogLines + 4)));
  });
}
