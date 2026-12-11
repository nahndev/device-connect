import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/errors/error_codes.dart';
import '../../../core/logging/logger.dart';
import '../../../core/network/mercure/mercure_contract.dart';
import '../../../core/network/mercure/mercure_event.dart';
import '../../../core/printing/pdf_printer.dart';
import '../../connection/domain/connection_repository.dart';
import '../../connection/domain/connection_status.dart';
import '../domain/printer.dart';
import '../domain/printer_log.dart';
import '../domain/printer_log_entry.dart';
import '../domain/printer_status.dart';
import '../domain/printers_repository.dart';
import 'printer_platform.dart';
import 'printers_service.dart';

const _testPageAsset = 'assets/print/test_page.pdf';
const _watchTimeout = Duration(seconds: 5);
const _watchRetryDelay = Duration(seconds: 30);

/// Display name and enabled flag; `null` = not set.
typedef _Settings = ({String? displayName, bool? isEnabled});

/// Merges Windows printers with their Leaneo settings (spec A4, B3):
/// - settings come from the sync response and `printer.config_changed`; a local change stays pending until a sync
///   carries it, so changes made offline reach Leaneo on reconnect;
/// - full sync after each (re)connection and each change of the Windows list, single-printer sync after a local edit;
/// - a printer gone from Windows stays listed as `notFound`.
class PrintersRepositoryImpl implements PrintersRepository {
  PrintersRepositoryImpl(
    this._service,
    this._platform,
    this._pdfPrinter,
    this._log,
    this._connection, {
    Future<List<int>> Function()? loadTestPage,
    Future<void> Function(Duration delay)? wait,
    DateTime Function()? now,
  }) : _loadTestPage = loadTestPage ?? _loadTestPageAsset,
       _wait = wait ?? Future<void>.delayed,
       _now = now ?? DateTime.now;

  static const _logger = Logger('printers');

  final PrintersService _service;
  final PrinterPlatform _platform;
  final PdfPrinter _pdfPrinter;
  final PrinterLog _log;
  final ConnectionRepository _connection;
  final Future<List<int>> Function() _loadTestPage;
  final Future<void> Function(Duration delay) _wait;
  final DateTime Function() _now;
  final _printers = StreamController<List<Printer>>.broadcast();
  final _subscriptions = <StreamSubscription<Object?>>[];

  final _settings = <String, _Settings>{};
  final _pending = <String, _Settings>{};
  var _windows = <WindowsPrinter>[];
  final _known = <String, Printer>{};
  var _isOnline = false;
  var _isRunning = false;

  @override
  Stream<List<Printer>> get printers => _printers.stream;

  @override
  List<Printer> get current => _known.values.toList();

  @override
  Future<void> start() async {
    if (_isRunning) return;
    _isRunning = true;
    _subscriptions
      ..add(_connection.changes.listen((change) => _isOnline = change.status == ConnectionStatus.connected))
      ..add(
        _connection.connected.listen((_) {
          _isOnline = true;
          unawaited(_sync(isFull: true));
        }),
      )
      ..add(_connection.events.where((e) => e.type == MercureContract.configChangedEvent).listen(_onConfigChanged));
    await refresh();
    unawaited(_watch());
  }

  @override
  Future<void> refresh() async {
    final List<WindowsPrinter> windows;
    try {
      windows = await _platform.list();
    } on AppError catch (error) {
      if (!_printers.isClosed) _printers.addError(error);
      return;
    }
    final isListChanged = !_sameList(windows, _windows);
    _windows = windows;
    _emit();
    if (isListChanged) await _sync(isFull: true);
  }

  @override
  Future<void> rename(String printerId, String displayName) => _edit(printerId, displayName: displayName);

  @override
  Future<void> setEnabled(String printerId, {required bool isEnabled}) => _edit(printerId, isEnabled: isEnabled);

  @override
  Future<void> printTestPage(String printerId) async {
    final printer = _known[printerId];
    if (printer == null) throw const AppError(ErrorCode.printerNotFound);
    final directory = await Directory.systemTemp.createTemp('leaneo_test_page_');
    try {
      final file = File('${directory.path}${Platform.pathSeparator}test_page.pdf');
      await file.writeAsBytes(await _loadTestPage());
      await _pdfPrinter.printPdf(printer.windowsName, file.path);
      _log.add(printerId, PrinterLogEntry(time: _now(), kind: PrinterLogKind.testPage));
    } on AppError catch (error) {
      _log.add(printerId, PrinterLogEntry(time: _now(), kind: PrinterLogKind.testPage, errorCode: error.code));
      rethrow;
    } on FileSystemException catch (error) {
      _log.add(
        printerId,
        PrinterLogEntry(time: _now(), kind: PrinterLogKind.testPage, errorCode: ErrorCode.printFailed),
      );
      throw AppError(ErrorCode.printFailed, error);
    } finally {
      await directory.delete(recursive: true);
    }
  }

  @override
  Future<void> dispose() async {
    _isRunning = false;
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _printers.close();
  }

  Future<void> _edit(String printerId, {String? displayName, bool? isEnabled}) async {
    final pending = _pending[printerId];
    _pending[printerId] = (
      displayName: displayName ?? pending?.displayName,
      isEnabled: isEnabled ?? pending?.isEnabled,
    );
    _emit();
    await _sync(isFull: false, onlyId: printerId);
  }

  Future<void> _watch() async {
    while (_isRunning) {
      try {
        if (await _platform.waitForChange(_watchTimeout) && _isRunning) await refresh();
      } on AppError catch (error) {
        _logger.error('Watching printers failed', error.code);
        await _wait(_watchRetryDelay);
      }
    }
  }

  /// Sends the printers with their pending changes; offline, they stay pending for the next full sync.
  Future<void> _sync({required bool isFull, String? onlyId}) async {
    if (!_isOnline) return;
    final sent = Map.of(_pending);
    try {
      final response = await _service.sync(
        isFull: isFull,
        printers: [
          for (final printer in _windows)
            if (isFull || printer.id == onlyId) _syncItem(printer, sent[printer.id]),
        ],
      );
      for (final MapEntry(:key, :value) in sent.entries) {
        if (_pending[key] == value) _pending.remove(key);
      }
      _applySettings(response, isPushed: false);
    } on AppError catch (error) {
      _logger.error('Printer sync failed', error.code);
    }
  }

  Map<String, Object?> _syncItem(WindowsPrinter printer, _Settings? pending) => {
    'id': printer.id,
    'windowsName': printer.name,
    'status': printer.status.name,
    'displayName': ?pending?.displayName,
    'enabled': ?pending?.isEnabled,
  };

  void _onConfigChanged(MercureEvent event) {
    final Object? data;
    try {
      data = jsonDecode(event.data);
    } on FormatException {
      return _logger.error('Unreadable ${event.type} event');
    }
    switch (data) {
      case {'printers': final List<Object?> items}:
        _applySettings(items.whereType<Map<String, Object?>>().toList(), isPushed: true);
      case {'command': 'refresh'}:
        unawaited(refresh());
      case {'command': 'testPage', 'printerId': final String printerId}:
        unawaited(printTestPage(printerId).catchError((Object _) {}, test: (error) => error is AppError));
    }
  }

  void _applySettings(List<Map<String, Object?>> items, {required bool isPushed}) {
    for (final item in items) {
      if (item case {'id': final String id}) {
        final settings = (displayName: item['displayName'] as String?, isEnabled: item['enabled'] as bool?);
        if (isPushed && settings != _settings[id]) {
          _log.add(id, PrinterLogEntry(time: _now(), kind: PrinterLogKind.configChanged));
        }
        _settings[id] = settings;
      }
    }
    _emit();
  }

  void _emit() {
    final current = {for (final printer in _windows) printer.id: printer};
    for (final printer in _windows) {
      final previous = _known[printer.id];
      if (previous != null && previous.status != printer.status) {
        _log.add(
          printer.id,
          PrinterLogEntry(time: _now(), kind: PrinterLogKind.statusChanged, detail: printer.status.name),
        );
      }
      _known[printer.id] = _merge(printer.id, printer.name, printer.status);
    }
    for (final MapEntry(:key, :value) in _known.entries.toList()) {
      if (!current.containsKey(key)) _known[key] = _merge(key, value.windowsName, PrinterStatus.notFound);
    }
    if (!_printers.isClosed) _printers.add(_known.values.toList());
  }

  Printer _merge(String id, String windowsName, PrinterStatus status) {
    final pending = _pending[id];
    final settings = _settings[id];
    return Printer(
      id: id,
      windowsName: windowsName,
      displayName: pending?.displayName ?? settings?.displayName ?? windowsName,
      status: status,
      isEnabled: pending?.isEnabled ?? settings?.isEnabled ?? true,
    );
  }
}

bool _sameList(List<WindowsPrinter> a, List<WindowsPrinter> b) =>
    a.length == b.length && [for (var i = 0; i < a.length; i++) a[i] == b[i]].every((same) => same);

Future<List<int>> _loadTestPageAsset() async => (await rootBundle.load(_testPageAsset)).buffer.asUint8List();
