import 'package:bloc_test/bloc_test.dart';
import 'package:device_connect/features/connection/presentation/bloc/connection_bloc.dart';

void main() {
  blocTest<ConnectionBloc, ConnectionState>(
    'reconnect moves a paired Connect to reconnecting',
    build: ConnectionBloc.new,
    seed: () => const ConnectionState(status: ConnectionStatus.failed),
    act: (bloc) => bloc.add(const ConnectionReconnectRequested()),
    expect: () => [const ConnectionState(status: ConnectionStatus.reconnecting)],
  );

  blocTest<ConnectionBloc, ConnectionState>(
    'reconnect is ignored when unpaired',
    build: ConnectionBloc.new,
    act: (bloc) => bloc.add(const ConnectionReconnectRequested()),
    expect: () => <ConnectionState>[],
  );

  blocTest<ConnectionBloc, ConnectionState>(
    'unpair resets the state',
    build: ConnectionBloc.new,
    seed: () => const ConnectionState(status: ConnectionStatus.connected, connectName: 'PC', siteName: 'Lyon'),
    act: (bloc) => bloc.add(const ConnectionUnpaired()),
    expect: () => [const ConnectionState()],
  );
}
