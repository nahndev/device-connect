import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import '../../../core/errors/app_error.dart';
import '../../../core/errors/error_codes.dart';
import '../../../core/logging/logger.dart';
import '../../../core/network/mercure/mercure_contract.dart';
import '../../../core/network/mercure/mercure_event.dart';
import '../../../core/printing/pdf_printer.dart';
import '../../connection/domain/connection_repository.dart';
import '../../printers/domain/printer_log.dart';
import '../../printers/domain/printer_log_entry.dart';
import '../../printers/domain/printer_status.dart';
import '../../printers/domain/printers_repository.dart';
import '../domain/print_job.dart';
import '../domain/print_job_status.dart';
import '../domain/print_jobs_repository.dart';
import 'pdf_downloader.dart';
import 'print_jobs_service.dart';

/// Prints jobs one at a time: detail → report `printing` → check the printer → download and check SHA-256 →
/// print → delete the file → report `printed` or `failed`. A 409 on a report means Leaneo cancelled the job: it
/// stops there, without reporting `failed`. Retries are decided by Leaneo, which sends the job again: the answer to
/// `failed` says when, and [cancelRetry] stops it.
class PrintJobsRepositoryImpl implements PrintJobsRepository {
  PrintJobsRepositoryImpl(
    this._service,
    this._downloader,
    this._pdfPrinter,
    this._printers,
    this._log,
    this._connection, {
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  static const _logger = Logger('print_jobs');

  final PrintJobsService _service;
  final PdfDownloader _downloader;
  final PdfPrinter _pdfPrinter;
  final PrintersRepository _printers;
  final PrinterLog _log;
  final ConnectionRepository _connection;
  final DateTime Function() _now;
  final _updates = StreamController<PrintJob>.broadcast();
  final _subscriptions = <StreamSubscription<Object?>>[];

  /// Waiting or printing; a job id is queued once until it is done.
  final _queue = Queue<String>();
  final _queuedIds = <String>{};
  var _isProcessing = false;

  @override
  Stream<PrintJob> get updates => _updates.stream;

  @override
  void start() {
    if (_subscriptions.isNotEmpty) return;
    _subscriptions
      ..add(_connection.events.where((e) => e.type == MercureContract.newJobEvent).listen(_onJobCreated))
      ..add(_connection.connected.listen((_) => unawaited(_fetchPending())));
  }

  @override
  Future<void> cancelRetry(PrintJob job) async {
    await _service.cancel(job.id);
    _emit(job.copyWith(status: PrintJobStatus.cancelled, errorCode: job.errorCode));
  }

  @override
  Future<void> dispose() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    _queue.clear();
    await _updates.close();
  }

  void _onJobCreated(MercureEvent event) {
    try {
      if (jsonDecode(event.data) case {'jobId': final String jobId}) return _enqueue(jobId);
    } on FormatException {
      // Logged below.
    }
    _logger.error('Unreadable ${event.type} event');
  }

  Future<void> _fetchPending() async {
    try {
      (await _service.pendingJobIds()).forEach(_enqueue);
    } on AppError catch (error) {
      _logger.error('Pending jobs not fetched', error.code);
    }
  }

  void _enqueue(String jobId) {
    if (!_queuedIds.add(jobId)) return;
    _queue.add(jobId);
    unawaited(_drain());
  }

  Future<void> _drain() async {
    if (_isProcessing) return;
    _isProcessing = true;
    try {
      while (_queue.isNotEmpty) {
        final jobId = _queue.removeFirst();
        await _process(jobId);
        _queuedIds.remove(jobId);
      }
    } finally {
      _isProcessing = false;
    }
  }

  Future<void> _process(String jobId) async {
    final _JobDetail detail;
    try {
      detail = _JobDetail.parse(await _service.jobDetail(jobId));
    } on AppError catch (error) {
      // Not reported: without the detail the job is fetched again as pending after the next reconnection.
      return _logger.error('Job detail not fetched', error.code);
    }
    var job = PrintJob(
      id: jobId,
      documentName: detail.documentName,
      printerName: detail.printerName,
      status: PrintJobStatus.printing,
      receivedAt: _now(),
      attempt: detail.attempt,
      maxAttempts: detail.maxAttempts,
    );
    _emit(job);
    try {
      await _service.reportStatus(jobId, PrintJobStatus.printing);
      await _print(detail);
      await _service.reportStatus(jobId, PrintJobStatus.printed);
      job = job.copyWith(status: PrintJobStatus.printed);
    } on AppError catch (error) {
      job = error.code == ErrorCode.jobCancelled
          ? job.copyWith(status: PrintJobStatus.cancelled, errorCode: error.code)
          : job.copyWith(
              status: PrintJobStatus.failed,
              errorCode: error.code,
              nextAttemptAt: await _reportFailed(jobId, error.code),
            );
    }
    _emit(job);
    _log.add(
      detail.printerId,
      PrinterLogEntry(time: _now(), kind: PrinterLogKind.job, detail: detail.documentName, errorCode: job.errorCode),
    );
  }

  Future<void> _print(_JobDetail detail) async {
    final printer = _printers.current.where((p) => p.id == detail.printerId).firstOrNull;
    if (printer == null || printer.status == PrinterStatus.notFound) throw const AppError(ErrorCode.printerNotFound);
    if (!printer.isEnabled) throw const AppError(ErrorCode.printerDisabled);
    final directory = await Directory.systemTemp.createTemp('leaneo_job_');
    try {
      final path = '${directory.path}${Platform.pathSeparator}document.pdf';
      await _downloader.download(detail.fileUrl, path, sha256Hex: detail.sha256);
      await _pdfPrinter.printPdf(printer.windowsName, path);
    } on FileSystemException catch (error) {
      throw AppError(ErrorCode.downloadFailed, error);
    } finally {
      await directory.delete(recursive: true);
    }
  }

  /// Returns when Leaneo prints the job again, if it does.
  Future<DateTime?> _reportFailed(String jobId, String errorCode) async {
    try {
      return await _service.reportStatus(jobId, PrintJobStatus.failed, errorCode: errorCode);
    } on AppError catch (error) {
      _logger.error('Failure not reported', error.code);
      return null;
    }
  }

  void _emit(PrintJob job) {
    if (!_updates.isClosed) _updates.add(job);
  }
}

class _JobDetail {
  const _JobDetail(
    this.documentName,
    this.printerId,
    this.printerName,
    this.fileUrl,
    this.sha256, {
    required this.attempt,
    required this.maxAttempts,
  });

  factory _JobDetail.parse(Map<String, Object?> json) => switch (json) {
    {
      'documentName': final String documentName,
      'printerId': final String printerId,
      'printerName': final String printerName,
      'fileUrl': final String fileUrl,
      'sha256': final String sha256,
    } =>
      _JobDetail(
        documentName,
        printerId,
        printerName,
        fileUrl,
        sha256,
        attempt: switch (json['attempt']) {
          final int attempt => attempt,
          _ => 1,
        },
        maxAttempts: switch (json['maxAttempts']) {
          final int maxAttempts => maxAttempts,
          _ => 1,
        },
      ),
    _ => throw const AppError(ErrorCode.serverError),
  };

  final String documentName;
  final String printerId;
  final String printerName;
  final String fileUrl;
  final String sha256;
  final int attempt;
  final int maxAttempts;
}
