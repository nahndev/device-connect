import 'dart:async';
import 'dart:math';

import 'package:dio/dio.dart';

import '../../../core/auth/device_key.dart';
import '../../../core/auth/token_provider.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/errors/error_codes.dart';
import '../../../core/logging/logger.dart';
import '../../../core/network/dio_error_mapper.dart';
import '../../../core/network/mercure/mercure_client.dart';
import '../../../core/network/mercure/mercure_contract.dart';
import '../../../core/network/mercure/mercure_event.dart';
import '../../../core/network/services/device_service.dart';
import '../../../core/storage/credentials.dart';
import '../../../core/storage/credentials_store.dart';
import '../domain/connection_change.dart';
import '../domain/connection_repository.dart';
import '../domain/connection_status.dart';

const _firstRetryDelay = Duration(seconds: 1);
const _maxRetryDelay = Duration(seconds: 60);

/// Errors a retry alone will not fix: shown as `failed` (the loop still retries).
const _needsActionErrors = {ErrorCode.proxyBlocked, ErrorCode.invalidServerUrl};

class ConnectionRepositoryImpl implements ConnectionRepository {
  ConnectionRepositoryImpl(
    this._mercure,
    this._tokens,
    this._store,
    this._service,
    this._key, {
    Future<void> Function(Duration delay)? wait,
  }) : _wait = wait ?? Future<void>.delayed {
    _revocationSubscription = _tokens.revocations.listen((_) => _onRevoked());
  }

  static const _logger = Logger('connection');

  final MercureClient _mercure;
  final TokenProvider _tokens;
  final CredentialsStore _store;
  final DeviceService _service;
  final DeviceKey _key;
  final Future<void> Function(Duration delay) _wait;
  final _changes = StreamController<ConnectionChange>.broadcast();
  final _events = StreamController<MercureEvent>.broadcast();
  final _connected = StreamController<void>.broadcast();
  late final StreamSubscription<void> _revocationSubscription;

  /// Bumped on every (re)start and stop; a loop whose generation is no longer current exits.
  var _generation = 0;
  var _isRunning = false;
  String? _lastEventId;
  CancelToken? _cancelToken;
  StreamSubscription<MercureEvent>? _subscription;
  Completer<void>? _listening;
  Completer<void>? _wakeUp;

  @override
  Stream<ConnectionChange> get changes => _changes.stream;

  @override
  Stream<MercureEvent> get events => _events.stream;

  @override
  Stream<void> get connected => _connected.stream;

  @override
  Future<Credentials?> loadCredentials() => _store.load();

  @override
  void start() {
    if (!_isRunning) _restart();
  }

  @override
  void reconnect() => _restart();

  @override
  Future<void> unpair() async {
    _stop();
    try {
      await _service.unpair();
    } on AppError catch (error) {
      _logger.error('Unpair not confirmed by the server', error.code);
    }
    await _clearLocal();
  }

  @override
  Future<void> dispose() async {
    _stop();
    await _revocationSubscription.cancel();
    await Future.wait([_changes.close(), _events.close(), _connected.close()]);
  }

  void _restart() {
    _interrupt();
    _isRunning = true;
    unawaited(_run(++_generation));
  }

  void _stop() {
    _generation++;
    _isRunning = false;
    _interrupt();
  }

  /// Ends the current connection attempt, subscription or backoff wait.
  void _interrupt() {
    _cancelToken?.cancel();
    unawaited(_subscription?.cancel());
    _subscription = null;
    for (final completer in [_listening, _wakeUp]) {
      if (completer != null && !completer.isCompleted) completer.complete();
    }
  }

  Future<void> _run(int generation) async {
    bool isCurrent() => generation == _generation;
    var attempt = 0;
    _emit(ConnectionStatus.reconnecting);
    while (isCurrent()) {
      String? errorCode;
      try {
        final credentials = await _store.load();
        if (credentials == null) throw const AppError(ErrorCode.deviceRevoked);
        final token = await _tokens.mercureToken();
        if (!isCurrent()) return;
        final events = await _mercure.subscribe(
          topic: MercureContract.topic(credentials.connectId),
          token: token,
          lastEventId: _lastEventId,
          cancelToken: _cancelToken = CancelToken(),
        );
        if (!isCurrent()) return;
        attempt = 0;
        _emit(ConnectionStatus.connected);
        _connected.add(null);
        await _listen(events);
      } on AppError catch (error) {
        if (!isCurrent()) return;
        if (error.code == ErrorCode.deviceRevoked) return _onRevoked();
        if (error.code == ErrorCode.unauthorized) _tokens.invalidate();
        errorCode = error.code;
      }
      if (!isCurrent()) return;
      _emit(
        _needsActionErrors.contains(errorCode) ? ConnectionStatus.failed : ConnectionStatus.reconnecting,
        errorCode: errorCode,
      );
      await _sleep(_retryDelay(attempt++));
    }
  }

  /// Completes when the hub closes the stream; throws [AppError] when it breaks.
  Future<void> _listen(Stream<MercureEvent> events) {
    final listening = _listening = Completer<void>();
    _subscription = events.listen(
      (event) {
        if (event.id.isNotEmpty) _lastEventId = event.id;
        _events.add(event);
      },
      onError: (Object error) {
        if (listening.isCompleted) return;
        listening.completeError(switch (error) {
          AppError() => error,
          DioException() => appErrorFromDio(error),
          _ => AppError(ErrorCode.noNetwork, error),
        });
      },
      onDone: () {
        if (!listening.isCompleted) listening.complete();
      },
      cancelOnError: true,
    );
    return listening.future;
  }

  Future<void> _sleep(Duration delay) {
    final wakeUp = _wakeUp = Completer<void>();
    return Future.any([_wait(delay), wakeUp.future]);
  }

  Duration _retryDelay(int attempt) => Duration(
    milliseconds: min(
      _firstRetryDelay.inMilliseconds * pow(2, min(attempt, 16)),
      _maxRetryDelay.inMilliseconds,
    ).toInt(),
  );

  Future<void> _onRevoked() async {
    if (!_isRunning) return;
    _stop();
    await _clearLocal();
    _emit(ConnectionStatus.unpaired, errorCode: ErrorCode.deviceRevoked);
  }

  Future<void> _clearLocal() async {
    _tokens.invalidate();
    _lastEventId = null;
    try {
      await _key.delete();
    } on AppError catch (error) {
      _logger.error('Device key not deleted', error.code);
    }
    await _store.clear();
  }

  void _emit(ConnectionStatus status, {String? errorCode}) {
    if (!_changes.isClosed) _changes.add(ConnectionChange(status, errorCode: errorCode));
  }
}
