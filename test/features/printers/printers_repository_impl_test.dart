import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:device_connect/core/errors/app_error.dart';
import 'package:device_connect/core/errors/error_codes.dart';
import 'package:device_connect/core/network/mercure/mercure_event.dart';
import 'package:device_connect/core/printing/pdf_printer.dart';
import 'package:device_connect/features/printers/data/memory_printer_log.dart';
import 'package:device_connect/features/printers/data/printer_platform.dart';
import 'package:device_connect/features/printers/data/printers_repository_impl.dart';
import 'package:device_connect/features/printers/data/printers_service.dart';
import 'package:device_connect/features/printers/domain/printer.dart';
import 'package:device_connect/features/printers/domain/printer_log_entry.dart';
import 'package:device_connect/features/printers/domain/printer_status.dart';

import '../../fake_http_adapter.dart';
import '../../fakes.dart';

class _FakePdfPrinter implements PdfPrinter {
  final printed = <({String printerName, String path, bool existed})>[];
  AppError? error;

  @override
  Future<void> printPdf(String printerName, String pdfPath) async {
    printed.add((printerName: printerName, path: pdfPath, existed: File(pdfPath).existsSync()));
    if (error case final error?) throw error;
  }
}

class _FakePlatform implements PrinterPlatform {
  _FakePlatform(this.printers);

  List<WindowsPrinter> printers;
  var listCount = 0;
  Completer<bool> change = Completer();

  @override
  Future<List<WindowsPrinter>> list() async {
    listCount++;
    return printers;
  }

  @override
  Future<bool> waitForChange(Duration timeout) => change.future;

  void signalChange() {
    final current = change;
    change = Completer();
    current.complete(true);
  }
}

const WindowsPrinter _hp = (id: 'p1', name: 'HP LaserJet', status: PrinterStatus.ready);
const WindowsPrinter _label = (id: 'p2', name: 'Zebra', status: PrinterStatus.offline);

/// Waits for real file I/O, which microtask settling does not cover.
Future<void> _until(bool Function() condition) async {
  for (var i = 0; i < 200 && !condition(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

Future<void> _settle() async {
  for (var i = 0; i < 20; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  late _FakePlatform platform;
  late _FakePdfPrinter pdfPrinter;
  late FakeConnectionRepository connection;
  late MemoryPrinterLog log;
  late List<Map<String, Object?>> syncs;
  late List<Map<String, Object?>> serverPrinters;
  late PrintersRepositoryImpl repository;
  late List<List<Printer>> lists;

  setUp(() async {
    platform = _FakePlatform([_hp, _label]);
    pdfPrinter = _FakePdfPrinter();
    connection = FakeConnectionRepository(testCredentials);
    log = MemoryPrinterLog();
    syncs = [];
    serverPrinters = [];
    final adapter = FakeHttpAdapter((options) {
      syncs.add(options.data as Map<String, Object?>);
      return jsonBody({'printers': serverPrinters});
    });
    repository = PrintersRepositoryImpl(
      PrintersService(fakeApiClient(adapter)),
      platform,
      pdfPrinter,
      log,
      connection,
      loadTestPage: () async => [37, 80, 68, 70],
      wait: (_) async {},
      now: () => DateTime(2026, 12, 11, 9),
    );
    lists = [];
    repository.printers.listen(lists.add);
    await repository.start();
  });

  tearDown(() => repository.dispose());

  Printer printer(String id) => lists.last.singleWhere((p) => p.id == id);

  Future<void> goOnline() async {
    connection.connectedController.add(null);
    await _settle();
  }

  test('lists Windows printers with their Windows name until Leaneo sets one', () {
    expect(lists.last, const [
      Printer(id: 'p1', windowsName: 'HP LaserJet', displayName: 'HP LaserJet', status: PrinterStatus.ready),
      Printer(id: 'p2', windowsName: 'Zebra', displayName: 'Zebra', status: PrinterStatus.offline),
    ]);
    expect(syncs, isEmpty);
  });

  test('a full sync on each connection applies the Leaneo settings', () async {
    serverPrinters = [
      {'id': 'p1', 'displayName': 'Accueil', 'enabled': false},
    ];

    await goOnline();

    expect(syncs.single, {
      'full': true,
      'printers': [
        {'id': 'p1', 'windowsName': 'HP LaserJet', 'status': 'ready'},
        {'id': 'p2', 'windowsName': 'Zebra', 'status': 'offline'},
      ],
    });
    expect(printer('p1').displayName, 'Accueil');
    expect(printer('p1').isEnabled, isFalse);
  });

  test('a change made offline stays pending until the next connection', () async {
    await repository.rename('p1', 'Accueil');
    await repository.setEnabled('p1', isEnabled: false);

    expect(syncs, isEmpty);
    expect(printer('p1').displayName, 'Accueil');

    serverPrinters = [
      {'id': 'p1', 'displayName': 'Accueil', 'enabled': false},
    ];
    await goOnline();
    expect((syncs.single['printers']! as List).first, {
      'id': 'p1',
      'windowsName': 'HP LaserJet',
      'status': 'ready',
      'displayName': 'Accueil',
      'enabled': false,
    });

    await goOnline();
    expect((syncs.last['printers']! as List).first, {'id': 'p1', 'windowsName': 'HP LaserJet', 'status': 'ready'});
    expect(printer('p1').displayName, 'Accueil');
  });

  test('a change made online syncs only that printer', () async {
    await goOnline();

    await repository.rename('p2', 'Nhãn');

    expect(syncs.last, {
      'full': false,
      'printers': [
        {'id': 'p2', 'windowsName': 'Zebra', 'status': 'offline', 'displayName': 'Nhãn'},
      ],
    });
  });

  test('applies settings pushed by Leaneo and logs them', () async {
    connection.eventsController.add(
      const MercureEvent(
        id: 'e1',
        type: 'printer.config_changed',
        data: '{"printers":[{"id":"p2","displayName":"Kho","enabled":false}]}',
      ),
    );
    await _settle();

    expect(printer('p2').displayName, 'Kho');
    expect(printer('p2').isEnabled, isFalse);
    expect((await log.watch('p2').first).single.kind, PrinterLogKind.configChanged);
  });

  test('runs the refresh and test page commands from Leaneo', () async {
    connection.eventsController
      ..add(const MercureEvent(id: 'e1', type: 'printer.config_changed', data: '{"command":"refresh"}'))
      ..add(
        const MercureEvent(id: 'e2', type: 'printer.config_changed', data: '{"command":"testPage","printerId":"p1"}'),
      );
    await _until(() => pdfPrinter.printed.isNotEmpty);

    expect(platform.listCount, 2);
    expect(pdfPrinter.printed.single.printerName, 'HP LaserJet');
  });

  test('prints the test page from a temporary file, deletes it and logs the result', () async {
    await repository.printTestPage('p1');

    final printed = pdfPrinter.printed.single;
    expect(printed.existed, isTrue);
    expect(File(printed.path).existsSync(), isFalse);
    expect(await log.watch('p1').first, [
      PrinterLogEntry(time: DateTime(2026, 12, 11, 9), kind: PrinterLogKind.testPage),
    ]);
  });

  test('a failed test page is logged, rethrown and its file deleted', () async {
    pdfPrinter.error = const AppError(ErrorCode.printFailed);

    await expectLater(
      repository.printTestPage('p1'),
      throwsA(isA<AppError>().having((e) => e.code, 'code', ErrorCode.printFailed)),
    );

    expect(File(pdfPrinter.printed.single.path).existsSync(), isFalse);
    expect((await log.watch('p1').first).single.errorCode, ErrorCode.printFailed);
  });

  test('follows Windows changes: status logged, a removed printer kept as not found, full sync', () async {
    await goOnline();
    platform.printers = [(id: 'p1', name: 'HP LaserJet', status: PrinterStatus.offline)];

    platform.signalChange();
    await _settle();

    expect(printer('p1').status, PrinterStatus.offline);
    expect(printer('p2').status, PrinterStatus.notFound);
    expect((await log.watch('p1').first).single.detail, 'offline');
    expect(syncs.last['full'], isTrue);
    expect(syncs.last['printers'], hasLength(1));
  });
}
