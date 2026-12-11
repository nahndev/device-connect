import 'dart:async';
import 'dart:convert';

import 'package:device_connect/core/auth/device_key.dart';
import 'package:device_connect/core/errors/app_error.dart';
import 'package:device_connect/core/errors/error_codes.dart';
import 'package:device_connect/core/network/mercure/mercure_event.dart';
import 'package:device_connect/core/storage/credentials.dart';
import 'package:device_connect/core/storage/credentials_store.dart';
import 'package:device_connect/core/storage/data_protector.dart';
import 'package:device_connect/features/connection/domain/connection_change.dart';
import 'package:device_connect/features/connection/domain/connection_repository.dart';
import 'package:device_connect/features/connection/domain/connection_status.dart';
import 'package:device_connect/features/diagnostics/domain/diagnostics_repository.dart';
import 'package:device_connect/features/pairing/domain/pairing_repository.dart';
import 'package:device_connect/features/print_jobs/domain/print_job.dart';
import 'package:device_connect/features/print_jobs/domain/print_job_status.dart';
import 'package:device_connect/features/print_jobs/domain/print_jobs_repository.dart';
import 'package:device_connect/features/printers/domain/printer.dart';
import 'package:device_connect/features/printers/domain/printers_repository.dart';
import 'package:device_connect/features/startup/domain/startup_repository.dart';
import 'package:device_connect/features/startup/domain/startup_status.dart';
import 'package:device_connect/features/tray/domain/tray_action.dart';
import 'package:device_connect/features/tray/domain/tray_repository.dart';

class FakeTrayRepository implements TrayRepository {
  final actionsController = StreamController<TrayAction>.broadcast();
  final shownStatuses = <ConnectionStatus>[];
  var isInitialized = false;
  var showWindowCount = 0;
  var isQuit = false;

  @override
  Stream<TrayAction> get actions => actionsController.stream;

  @override
  Future<void> init() async => isInitialized = true;

  @override
  Future<void> showStatus(ConnectionStatus status) async => shownStatuses.add(status);

  @override
  Future<void> showWindow() async => showWindowCount++;

  @override
  Future<void> quit() async => isQuit = true;

  @override
  Future<void> dispose() => actionsController.close();
}

class FakePrintersRepository implements PrintersRepository {
  FakePrintersRepository([this.list = const []]);

  List<Printer> list;
  AppError? error;
  AppError? testPageError;
  final testPagePrinterIds = <String>[];
  final _printers = StreamController<List<Printer>>.broadcast();

  @override
  Stream<List<Printer>> get printers => _printers.stream;

  @override
  List<Printer> get current => list;

  @override
  Future<void> start() => refresh();

  @override
  Future<void> refresh() async {
    if (error case final error?) return _printers.addError(error);
    _printers.add(list);
  }

  @override
  Future<void> rename(String printerId, String displayName) async {
    list = [for (final p in list) p.id == printerId ? p.copyWith(displayName: displayName) : p];
    await refresh();
  }

  @override
  Future<void> setEnabled(String printerId, {required bool isEnabled}) async {
    list = [for (final p in list) p.id == printerId ? p.copyWith(isEnabled: isEnabled) : p];
    await refresh();
  }

  @override
  Future<void> printTestPage(String printerId) async {
    testPagePrinterIds.add(printerId);
    if (testPageError case final error?) throw error;
  }

  @override
  Future<void> dispose() => _printers.close();
}

class FakeDiagnosticsRepository implements DiagnosticsRepository {
  AppError? error;

  @override
  Future<void> checkConnection() async {
    if (error case final error?) throw error;
  }
}

/// Reversible stand-in for DPAPI.
class FakeDataProtector implements DataProtector {
  @override
  Future<String> protect(String plainText) async => base64Encode(utf8.encode(plainText));

  @override
  Future<String> unprotect(String protectedText) async => utf8.decode(base64Decode(protectedText));
}

class FakeCredentialsStore implements CredentialsStore {
  FakeCredentialsStore([this.credentials]);

  Credentials? credentials;

  @override
  Future<Credentials?> load() async => credentials;

  @override
  Future<void> save(Credentials credentials) async => this.credentials = credentials;

  @override
  Future<void> clear() async => credentials = null;
}

const testCredentials = Credentials(
  connectId: '0b6f6c1e-0000-4000-8000-000000000001',
  connectName: 'Quầy lễ tân',
  siteName: 'Hà Nội',
  customerName: 'Acme',
);

class FakeDeviceKey implements DeviceKey {
  var isCreated = false;
  AppError? error;

  @override
  Future<void> ensure() async {
    if (error case final error?) throw error;
    isCreated = true;
  }

  @override
  Future<Map<String, Object?>> publicJwk() async => {'kty': 'EC', 'crv': 'P-256', 'x': 'x', 'y': 'y'};

  @override
  Future<String> sign(String data) async => 'sig';

  @override
  Future<void> delete() async => isCreated = false;
}

class FakePairingRepository implements PairingRepository {
  AppError? error;
  final codes = <String>[];
  var browserCount = 0;
  Completer<Credentials>? browser;

  @override
  Future<Credentials> pairWithCode(String code) async {
    codes.add(code);
    if (error case final error?) throw error;
    return testCredentials;
  }

  /// Waits on [browser] when set, like a real browser round trip.
  @override
  Future<Credentials> pairWithBrowser() async {
    browserCount++;
    if (browser case final browser?) return browser.future;
    if (error case final error?) throw error;
    return testCredentials;
  }

  @override
  void cancelBrowserPairing() => browser?.completeError(const AppError(ErrorCode.pairingCancelled));
}

class FakeConnectionRepository implements ConnectionRepository {
  FakeConnectionRepository([this.credentials]);

  Credentials? credentials;
  final changesController = StreamController<ConnectionChange>.broadcast();
  var startCount = 0;
  var reconnectCount = 0;
  var isUnpaired = false;

  @override
  Stream<ConnectionChange> get changes => changesController.stream;

  final eventsController = StreamController<MercureEvent>.broadcast();
  final connectedController = StreamController<void>.broadcast();

  @override
  Stream<MercureEvent> get events => eventsController.stream;

  @override
  Stream<void> get connected => connectedController.stream;

  @override
  Future<Credentials?> loadCredentials() async => credentials;

  @override
  void start() => startCount++;

  @override
  void reconnect() => reconnectCount++;

  @override
  Future<void> unpair() async {
    isUnpaired = true;
    credentials = null;
  }

  @override
  Future<void> dispose() async {
    await Future.wait([changesController.close(), eventsController.close(), connectedController.close()]);
  }
}

class FakePrintJobsRepository implements PrintJobsRepository {
  final updatesController = StreamController<PrintJob>.broadcast();
  var isStarted = false;

  @override
  Stream<PrintJob> get updates => updatesController.stream;

  final cancelledRetries = <String>[];
  AppError? cancelRetryError;

  @override
  void start() => isStarted = true;

  @override
  Future<void> cancelRetry(PrintJob job) async {
    if (cancelRetryError case final error?) throw error;
    cancelledRetries.add(job.id);
    updatesController.add(job.copyWith(status: PrintJobStatus.cancelled, errorCode: job.errorCode));
  }

  @override
  Future<void> dispose() => updatesController.close();
}

class FakeStartupRepository implements StartupRepository {
  FakeStartupRepository([this.status = StartupStatus.enabled]);

  StartupStatus status;
  AppError? error;
  var settingsOpenCount = 0;

  @override
  Future<StartupStatus> load() async {
    if (error case final error?) throw error;
    return status;
  }

  @override
  Future<StartupStatus> setEnabled({required bool isEnabled}) async {
    if (error case final error?) throw error;
    if (status.canChange) status = isEnabled ? StartupStatus.enabled : StartupStatus.disabled;
    return status;
  }

  @override
  Future<void> openSystemSettings() async {
    if (error case final error?) throw error;
    settingsOpenCount++;
  }
}
