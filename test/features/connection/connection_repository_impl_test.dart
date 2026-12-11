import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:device_connect/core/auth/token_provider.dart';
import 'package:device_connect/core/errors/app_error.dart';
import 'package:device_connect/core/errors/error_codes.dart';
import 'package:device_connect/core/network/mercure/mercure_client.dart';
import 'package:device_connect/core/network/mercure/mercure_event.dart';
import 'package:device_connect/core/network/services/device_service.dart';
import 'package:device_connect/features/connection/data/connection_repository_impl.dart';
import 'package:device_connect/features/connection/domain/connection_change.dart';
import 'package:device_connect/features/connection/domain/connection_status.dart';

import '../../fake_http_adapter.dart';
import '../../fakes.dart';

/// Each `subscribe` takes the next result: a [StreamController] to connect, or an [AppError] to fail.
/// With none left it never answers, which parks the loop.
class _FakeMercureClient implements MercureClient {
  final results = <Object>[];
  final calls = <({String topic, String token, String? lastEventId})>[];

  @override
  Future<Stream<MercureEvent>> subscribe({
    required String topic,
    required String token,
    String? lastEventId,
    CancelToken? cancelToken,
  }) async {
    calls.add((topic: topic, token: token, lastEventId: lastEventId));
    if (results.isEmpty) return Completer<Stream<MercureEvent>>().future;
    return switch (results.removeAt(0)) {
      final StreamController<MercureEvent> controller => controller.stream,
      final AppError error => throw error,
      final other => throw StateError('Unexpected $other'),
    };
  }
}

class _FakeTokenProvider implements TokenProvider {
  final revocationsController = StreamController<void>.broadcast();
  AppError? error;
  var invalidateCount = 0;

  @override
  Stream<void> get revocations => revocationsController.stream;

  @override
  Future<String> accessToken() async => 'at';

  @override
  Future<String> mercureToken() async {
    if (error case final error?) throw error;
    return 'mt';
  }

  @override
  void invalidate() => invalidateCount++;

  @override
  void reportRevoked() => revocationsController.add(null);

  @override
  Future<void> dispose() => revocationsController.close();
}

Future<void> _settle() async {
  for (var i = 0; i < 20; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

const _noNetwork = AppError(ErrorCode.noNetwork);

void main() {
  late _FakeMercureClient mercure;
  late _FakeTokenProvider tokens;
  late FakeCredentialsStore store;
  late FakeDeviceKey key;
  late FakeHttpAdapter api;
  late List<Duration> delays;
  late ConnectionRepositoryImpl repository;
  late List<ConnectionChange> changes;

  setUp(() {
    mercure = _FakeMercureClient();
    tokens = _FakeTokenProvider();
    store = FakeCredentialsStore(testCredentials);
    key = FakeDeviceKey()..isCreated = true;
    api = FakeHttpAdapter((_) => jsonBody(null, 204));
    delays = [];
    repository = ConnectionRepositoryImpl(
      mercure,
      tokens,
      store,
      DeviceService(fakeApiClient(api)),
      key,
      wait: (delay) async => delays.add(delay),
    );
    changes = [];
    repository.changes.listen(changes.add);
  });

  tearDown(() => repository.dispose());

  test('subscribes to the Connect topic, then forwards events', () async {
    final hub = StreamController<MercureEvent>();
    mercure.results.add(hub);
    final events = <MercureEvent>[];
    repository.events.listen(events.add);
    var connectedCount = 0;
    repository.connected.listen((_) => connectedCount++);

    repository.start();
    await _settle();
    hub.add(const MercureEvent(id: 'e1', type: 'job.created', data: '{}'));
    await _settle();

    expect(mercure.calls.single, (topic: '/connect/${testCredentials.connectId}', token: 'mt', lastEventId: null));
    expect(changes, const [
      ConnectionChange(ConnectionStatus.reconnecting),
      ConnectionChange(ConnectionStatus.connected),
    ]);
    expect(events, [const MercureEvent(id: 'e1', type: 'job.created', data: '{}')]);
    expect(connectedCount, 1);
  });

  test('reconnects after the hub closes, sending the last event id', () async {
    final hub = StreamController<MercureEvent>();
    mercure.results.addAll([hub, StreamController<MercureEvent>()]);

    repository.start();
    await _settle();
    hub.add(const MercureEvent(id: 'e7', type: 'job.created', data: '{}'));
    await hub.close();
    await _settle();

    expect(mercure.calls.map((c) => c.lastEventId), [null, 'e7']);
    expect(delays, [const Duration(seconds: 1)]);
    expect(changes.last, const ConnectionChange(ConnectionStatus.connected));
  });

  test('backs off exponentially up to 60 s, and starts over once connected', () async {
    mercure.results.addAll([...List.filled(8, _noNetwork), StreamController<MercureEvent>()]);

    repository.start();
    await _settle();

    expect(delays.map((d) => d.inSeconds), [1, 2, 4, 8, 16, 32, 60, 60]);
    expect(changes[1], const ConnectionChange(ConnectionStatus.reconnecting, errorCode: ErrorCode.noNetwork));
    expect(changes.last, const ConnectionChange(ConnectionStatus.connected));
  });

  test('errors a retry will not fix are shown as failed', () async {
    mercure.results.add(const AppError(ErrorCode.proxyBlocked));

    repository.start();
    await _settle();

    expect(changes, contains(const ConnectionChange(ConnectionStatus.failed, errorCode: ErrorCode.proxyBlocked)));
  });

  test('a refused Mercure token is renewed', () async {
    mercure.results.addAll([const AppError(ErrorCode.unauthorized), StreamController<MercureEvent>()]);

    repository.start();
    await _settle();

    expect(tokens.invalidateCount, 1);
    expect(changes.last, const ConnectionChange(ConnectionStatus.connected));
  });

  test('a revoked token stops the loop and deletes the credentials and key', () async {
    tokens.error = const AppError(ErrorCode.deviceRevoked);

    repository.start();
    await _settle();

    expect(changes.last, const ConnectionChange(ConnectionStatus.unpaired, errorCode: ErrorCode.deviceRevoked));
    expect(store.credentials, isNull);
    expect(key.isCreated, isFalse);
    expect(mercure.calls, isEmpty);
  });

  test('a revocation reported by another API call closes the connection', () async {
    final hub = StreamController<MercureEvent>();
    mercure.results.add(hub);

    repository.start();
    await _settle();
    tokens.reportRevoked();
    await _settle();

    expect(hub.hasListener, isFalse);
    expect(changes.last, const ConnectionChange(ConnectionStatus.unpaired, errorCode: ErrorCode.deviceRevoked));
    expect(store.credentials, isNull);
  });

  test('reconnect drops the current connection and connects again', () async {
    final first = StreamController<MercureEvent>();
    mercure.results.addAll([first, StreamController<MercureEvent>()]);

    repository.start();
    await _settle();
    repository.reconnect();
    await _settle();

    expect(first.hasListener, isFalse);
    expect(mercure.calls, hasLength(2));
    expect(delays, isEmpty);
    expect(changes.last, const ConnectionChange(ConnectionStatus.connected));
  });

  test('unpair tells Leaneo, then deletes the credentials and key even if the call fails', () async {
    api = FakeHttpAdapter((_) => jsonBody({'error': 'X'}, 503));
    repository = ConnectionRepositoryImpl(mercure, tokens, store, DeviceService(fakeApiClient(api)), key);
    final hub = StreamController<MercureEvent>();
    mercure.results.add(hub);

    repository.start();
    await _settle();
    await repository.unpair();

    expect(api.requests.single.path, '/unpair');
    expect(hub.hasListener, isFalse);
    expect(store.credentials, isNull);
    expect(key.isCreated, isFalse);
  });
}
