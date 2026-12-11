import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:device_connect/core/errors/app_error.dart';
import 'package:device_connect/core/errors/error_codes.dart';
import 'package:device_connect/core/network/mercure/mercure_event.dart';
import 'package:device_connect/core/printing/pdf_printer.dart';
import 'package:device_connect/features/print_jobs/data/pdf_downloader.dart';
import 'package:device_connect/features/print_jobs/data/print_jobs_repository_impl.dart';
import 'package:device_connect/features/print_jobs/data/print_jobs_service.dart';
import 'package:device_connect/features/print_jobs/domain/print_job.dart';
import 'package:device_connect/features/print_jobs/domain/print_job_status.dart';
import 'package:device_connect/features/printers/data/memory_printer_log.dart';
import 'package:device_connect/features/printers/domain/printer.dart';
import 'package:device_connect/features/printers/domain/printer_log_entry.dart';
import 'package:device_connect/features/printers/domain/printer_status.dart';

import '../../fake_http_adapter.dart';
import '../../fakes.dart';

class _FakeDownloader implements PdfDownloader {
  final paths = <String>[];
  AppError? error;

  @override
  Future<void> download(String url, String path, {required String sha256Hex}) async {
    paths.add(path);
    await File(path).writeAsString('%PDF');
    if (error case final error?) throw error;
  }
}

class _FakePdfPrinter implements PdfPrinter {
  final printed = <({String printerName, bool existed})>[];
  AppError? error;

  @override
  Future<void> printPdf(String printerName, String pdfPath) async {
    printed.add((printerName: printerName, existed: File(pdfPath).existsSync()));
    if (error case final error?) throw error;
  }
}

const _printer = Printer(id: 'p1', windowsName: 'HP LaserJet', displayName: 'Accueil', status: PrinterStatus.ready);

Map<String, Object?> _detail(String id) => {
  'id': id,
  'documentName': 'Facture $id.pdf',
  'printerId': 'p1',
  'printerName': 'Accueil',
  'fileUrl': 'https://files.test/$id.pdf',
  'sha256': 'abc',
  'attempt': 1,
  'maxAttempts': 3,
};

/// Waits for real file I/O, which microtask settling does not cover.
Future<void> _until(bool Function() condition) async {
  for (var i = 0; i < 200 && !condition(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

void main() {
  late FakeConnectionRepository connection;
  late FakePrintersRepository printers;
  late _FakeDownloader downloader;
  late _FakePdfPrinter pdfPrinter;
  late MemoryPrinterLog log;
  late List<String> pendingIds;
  late int? statusError;
  late String? nextAttemptAt;
  late List<String> cancelled;
  late List<Map<String, Object?>> reports;
  late List<PrintJob> updates;
  late PrintJobsRepositoryImpl repository;

  setUp(() {
    connection = FakeConnectionRepository(testCredentials);
    printers = FakePrintersRepository([_printer]);
    downloader = _FakeDownloader();
    pdfPrinter = _FakePdfPrinter();
    log = MemoryPrinterLog();
    pendingIds = [];
    statusError = null;
    nextAttemptAt = null;
    cancelled = [];
    reports = [];
    final adapter = FakeHttpAdapter((options) {
      if (options.method == 'POST' && options.path.endsWith('/cancel')) {
        cancelled.add(options.path.split('/')[2]);
        return statusError == null ? jsonBody(null, 204) : jsonBody({'error': 'X'}, statusError!);
      }
      if (options.method == 'POST') {
        final report = options.data as Map<String, Object?>;
        reports.add({'job': options.path.split('/')[2], ...report});
        if (statusError != null) return jsonBody({'error': 'X'}, statusError!);
        return report['status'] == 'failed' ? jsonBody({'nextAttemptAt': nextAttemptAt}) : jsonBody(null, 204);
      }
      if (options.path == '/jobs') {
        return jsonBody({
          'jobs': [
            for (final id in pendingIds) {'id': id},
          ],
        });
      }
      return jsonBody(_detail(options.path.split('/').last));
    });
    repository = PrintJobsRepositoryImpl(
      PrintJobsService(fakeApiClient(adapter)),
      downloader,
      pdfPrinter,
      printers,
      log,
      connection,
      now: () => DateTime(2026, 12, 11, 9),
    );
    updates = [];
    repository.updates.listen(updates.add);
    repository.start();
  });

  tearDown(() => repository.dispose());

  void jobCreated(String id) =>
      connection.eventsController.add(MercureEvent(id: 'e-$id', type: 'job.created', data: '{"jobId":"$id"}'));

  Future<void> untilDone(int count) =>
      _until(() => updates.where((job) => job.status != PrintJobStatus.printing).length >= count);

  test('prints a job: printing, download, print, delete, printed', () async {
    jobCreated('j1');
    await untilDone(1);

    expect(reports, [
      {'job': 'j1', 'status': 'printing'},
      {'job': 'j1', 'status': 'printed'},
    ]);
    expect(pdfPrinter.printed.single, (printerName: 'HP LaserJet', existed: true));
    expect(File(downloader.paths.single).existsSync(), isFalse);
    expect(updates.map((j) => j.status), [PrintJobStatus.printing, PrintJobStatus.printed]);
    expect(updates.last.documentName, 'Facture j1.pdf');
    expect(updates.last.printerName, 'Accueil');
    final entry = (await log.watch('p1').first).single;
    expect((entry.kind, entry.detail, entry.errorCode), (PrinterLogKind.job, 'Facture j1.pdf', null));
  });

  test('a wrong checksum fails the job, prints nothing and deletes the file', () async {
    downloader.error = const AppError(ErrorCode.checksumMismatch);

    jobCreated('j1');
    await untilDone(1);

    expect(pdfPrinter.printed, isEmpty);
    expect(File(downloader.paths.single).existsSync(), isFalse);
    expect(reports.last, {'job': 'j1', 'status': 'failed', 'errorCode': ErrorCode.checksumMismatch});
    expect(updates.last.errorCode, ErrorCode.checksumMismatch);
  });

  test('a disabled printer fails the job without downloading', () async {
    printers.list = [_printer.copyWith(isEnabled: false)];

    jobCreated('j1');
    await untilDone(1);

    expect(downloader.paths, isEmpty);
    expect(reports.last, {'job': 'j1', 'status': 'failed', 'errorCode': ErrorCode.printerDisabled});
  });

  test('a printer gone from Windows fails the job', () async {
    printers.list = [_printer.copyWith(status: PrinterStatus.notFound)];

    jobCreated('j1');
    await untilDone(1);

    expect(reports.last['errorCode'], ErrorCode.printerNotFound);
  });

  test('a print error is reported and the file still deleted', () async {
    pdfPrinter.error = const AppError(ErrorCode.printFailed);

    jobCreated('j1');
    await untilDone(1);

    expect(File(downloader.paths.single).existsSync(), isFalse);
    expect(reports.last, {'job': 'j1', 'status': 'failed', 'errorCode': ErrorCode.printFailed});
    expect((await log.watch('p1').first).single.errorCode, ErrorCode.printFailed);
  });

  test('a job cancelled in Leaneo (409) stops without reporting failed', () async {
    statusError = 409;

    jobCreated('j1');
    await untilDone(1);

    expect(reports, [
      {'job': 'j1', 'status': 'printing'},
    ]);
    expect(pdfPrinter.printed, isEmpty);
    expect(updates.last.status, PrintJobStatus.cancelled);
  });

  test('fetches pending jobs after each connection and prints them one at a time, once each', () async {
    pendingIds = ['j1', 'j2'];

    connection.connectedController.add(null);
    jobCreated('j2');
    await untilDone(2);

    final steps = reports.map((r) => '${r['job']} ${r['status']}').toList();
    final first = steps.first.split(' ').first;
    final second = first == 'j1' ? 'j2' : 'j1';
    expect(steps, ['$first printing', '$first printed', '$second printing', '$second printed']);
    expect(pdfPrinter.printed, hasLength(2));
  });

  test('a job sent again after it finished is printed again', () async {
    jobCreated('j1');
    await untilDone(1);
    jobCreated('j1');
    await untilDone(2);

    expect(pdfPrinter.printed, hasLength(2));
  });

  test('a failed job shows when Leaneo prints it again', () async {
    pdfPrinter.error = const AppError(ErrorCode.printFailed);
    nextAttemptAt = '2026-12-11T09:00:30Z';

    jobCreated('j1');
    await untilDone(1);

    final job = updates.last;
    expect((job.status, job.attempt, job.maxAttempts), (PrintJobStatus.failed, 1, 3));
    expect(job.nextAttemptAt!.isAtSameMomentAs(DateTime.utc(2026, 12, 11, 9, 0, 30)), isTrue);
    expect(job.isRetryScheduled, isTrue);
  });

  test('no retry shown after the last attempt', () async {
    pdfPrinter.error = const AppError(ErrorCode.printFailed);

    jobCreated('j1');
    await untilDone(1);

    expect(updates.last.isRetryScheduled, isFalse);
  });

  test('cancelling a retry cancels the job in Leaneo and shows it cancelled', () async {
    final job = PrintJob(
      id: 'j1',
      documentName: 'Facture j1.pdf',
      printerName: 'Accueil',
      status: PrintJobStatus.failed,
      receivedAt: DateTime(2026, 12, 11, 9),
      errorCode: ErrorCode.printFailed,
      nextAttemptAt: DateTime(2026, 12, 11, 9, 0, 30),
    );

    await repository.cancelRetry(job);
    await Future<void>.delayed(Duration.zero);

    expect(cancelled, ['j1']);
    expect(updates.single, job.copyWith(status: PrintJobStatus.cancelled, errorCode: ErrorCode.printFailed));
  });

  test('a retry that already started cannot be cancelled', () async {
    statusError = 409;
    final job = PrintJob(
      id: 'j1',
      documentName: 'Facture j1.pdf',
      printerName: 'Accueil',
      status: PrintJobStatus.failed,
      receivedAt: DateTime(2026, 12, 11, 9),
      nextAttemptAt: DateTime(2026, 12, 11, 9, 0, 30),
    );

    await expectLater(
      repository.cancelRetry(job),
      throwsA(isA<AppError>().having((e) => e.code, 'code', ErrorCode.jobNotCancellable)),
    );
    expect(updates, isEmpty);
  });
}
