import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:device_connect/core/errors/error_codes.dart';
import 'package:device_connect/features/connection/domain/connection_change.dart';
import 'package:device_connect/features/connection/presentation/bloc/connection_bloc.dart';

import '../../fakes.dart';

const _paired = ConnectionState(
  status: ConnectionStatus.reconnecting,
  isLoaded: true,
  connectName: 'Quầy lễ tân',
  siteName: 'Hà Nội',
  customerName: 'Acme',
);

void main() {
  late FakeConnectionRepository repository;

  setUp(() => repository = FakeConnectionRepository());

  blocTest<ConnectionBloc, ConnectionState>(
    'starts unpaired when nothing is saved',
    build: () => ConnectionBloc(repository),
    act: (bloc) => bloc.add(const ConnectionStarted()),
    expect: () => [const ConnectionState(isLoaded: true)],
    verify: (_) => expect(repository.startCount, 0),
  );

  blocTest<ConnectionBloc, ConnectionState>(
    'starts paired from saved credentials and connects',
    build: () => ConnectionBloc(repository..credentials = testCredentials),
    act: (bloc) => bloc.add(const ConnectionStarted()),
    expect: () => [_paired],
    verify: (_) => expect(repository.startCount, 1),
  );

  blocTest<ConnectionBloc, ConnectionState>(
    'pairing fills the Connect info and connects',
    build: () => ConnectionBloc(repository),
    act: (bloc) => bloc.add(const ConnectionPaired(testCredentials)),
    expect: () => [_paired],
    verify: (_) => expect(repository.startCount, 1),
  );

  blocTest<ConnectionBloc, ConnectionState>(
    'follows the repository status and error',
    build: () => ConnectionBloc(repository),
    seed: () => _paired,
    act: (bloc) async {
      repository.changesController.add(const ConnectionChange(ConnectionStatus.connected));
      await Future<void>.delayed(Duration.zero);
      repository.changesController.add(
        const ConnectionChange(ConnectionStatus.failed, errorCode: ErrorCode.proxyBlocked),
      );
    },
    expect: () => [
      _paired.copyWith(status: ConnectionStatus.connected),
      _paired.copyWith(status: ConnectionStatus.failed, errorCode: ErrorCode.proxyBlocked),
    ],
  );

  blocTest<ConnectionBloc, ConnectionState>(
    'a revoked Connect goes back to pairing with the reason',
    build: () => ConnectionBloc(repository),
    seed: () => _paired,
    act: (bloc) => repository.changesController.add(
      const ConnectionChange(ConnectionStatus.unpaired, errorCode: ErrorCode.deviceRevoked),
    ),
    expect: () => [const ConnectionState(isLoaded: true, errorCode: ErrorCode.deviceRevoked)],
  );

  blocTest<ConnectionBloc, ConnectionState>(
    'reconnect restarts the loop when paired',
    build: () => ConnectionBloc(repository),
    seed: () => _paired.copyWith(status: ConnectionStatus.failed, errorCode: ErrorCode.noNetwork),
    act: (bloc) => bloc.add(const ConnectionReconnectRequested()),
    expect: () => [_paired],
    verify: (_) => expect(repository.reconnectCount, 1),
  );

  blocTest<ConnectionBloc, ConnectionState>(
    'reconnect is ignored when unpaired',
    build: () => ConnectionBloc(repository),
    act: (bloc) => bloc.add(const ConnectionReconnectRequested()),
    expect: () => <ConnectionState>[],
    verify: (_) => expect(repository.reconnectCount, 0),
  );

  blocTest<ConnectionBloc, ConnectionState>(
    'unpair resets the state and unpairs in the repository',
    build: () => ConnectionBloc(repository),
    seed: () => _paired,
    act: (bloc) => bloc.add(const ConnectionUnpaired()),
    expect: () => [const ConnectionState(isLoaded: true)],
    verify: (_) => expect(repository.isUnpaired, isTrue),
  );
}
