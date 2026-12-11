import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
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
  blocTest<ConnectionBloc, ConnectionState>(
    'starts unpaired when nothing is saved',
    build: () => ConnectionBloc(FakeCredentialsStore()),
    act: (bloc) => bloc.add(const ConnectionStarted()),
    expect: () => [const ConnectionState(isLoaded: true)],
  );

  blocTest<ConnectionBloc, ConnectionState>(
    'starts paired from saved credentials',
    build: () => ConnectionBloc(FakeCredentialsStore(testCredentials)),
    act: (bloc) => bloc.add(const ConnectionStarted()),
    expect: () => [_paired],
  );

  blocTest<ConnectionBloc, ConnectionState>(
    'pairing fills the Connect info',
    build: () => ConnectionBloc(FakeCredentialsStore()),
    act: (bloc) => bloc.add(const ConnectionPaired(testCredentials)),
    expect: () => [_paired],
  );

  blocTest<ConnectionBloc, ConnectionState>(
    'reconnect moves a paired Connect to reconnecting',
    build: () => ConnectionBloc(FakeCredentialsStore()),
    seed: () => const ConnectionState(status: ConnectionStatus.failed),
    act: (bloc) => bloc.add(const ConnectionReconnectRequested()),
    expect: () => [const ConnectionState(status: ConnectionStatus.reconnecting)],
  );

  blocTest<ConnectionBloc, ConnectionState>(
    'reconnect is ignored when unpaired',
    build: () => ConnectionBloc(FakeCredentialsStore()),
    act: (bloc) => bloc.add(const ConnectionReconnectRequested()),
    expect: () => <ConnectionState>[],
  );

  final store = FakeCredentialsStore(testCredentials);
  blocTest<ConnectionBloc, ConnectionState>(
    'unpair resets the state and clears the credentials',
    build: () => ConnectionBloc(store),
    seed: () => _paired,
    act: (bloc) => bloc.add(const ConnectionUnpaired()),
    expect: () => [const ConnectionState(isLoaded: true)],
    verify: (_) => expect(store.credentials, isNull),
  );
}
