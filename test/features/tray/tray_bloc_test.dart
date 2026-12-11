import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:device_connect/features/connection/presentation/bloc/connection_bloc.dart';
import 'package:device_connect/features/tray/domain/tray_action.dart';
import 'package:device_connect/features/tray/presentation/bloc/tray_bloc.dart';

import '../../fakes.dart';

void main() {
  late FakeTrayRepository tray;
  late ConnectionBloc connection;

  setUp(() {
    tray = FakeTrayRepository();
    connection = ConnectionBloc(FakeConnectionRepository());
  });

  tearDown(() => connection.close());

  blocTest<TrayBloc, TrayState>(
    'shows the current status, then follows connection changes',
    build: () => TrayBloc(tray, connection),
    act: (bloc) async {
      bloc.add(const TrayStarted());
      await Future<void>.delayed(Duration.zero);
      connection.add(const ConnectionPaired(testCredentials));
      await Future<void>.delayed(Duration.zero);
      connection.add(const ConnectionStatusChanged(ConnectionStatus.connected));
    },
    expect: () => const [
      TrayState(status: ConnectionStatus.unpaired),
      TrayState(status: ConnectionStatus.reconnecting),
      TrayState(status: ConnectionStatus.connected),
    ],
    verify: (_) {
      expect(tray.isInitialized, isTrue);
      expect(tray.shownStatuses, [
        ConnectionStatus.unpaired,
        ConnectionStatus.reconnecting,
        ConnectionStatus.connected,
      ]);
    },
  );

  blocTest<TrayBloc, TrayState>(
    'handles the tray menu',
    build: () => TrayBloc(tray, connection),
    seed: () => const TrayState(status: ConnectionStatus.failed),
    act: (bloc) async {
      connection
        ..add(const ConnectionPaired(testCredentials))
        ..add(const ConnectionStatusChanged(ConnectionStatus.failed));
      bloc.add(const TrayStarted());
      await Future<void>.delayed(Duration.zero);
      tray.actionsController
        ..add(TrayAction.open)
        ..add(TrayAction.reconnect)
        ..add(TrayAction.quit);
    },
    wait: const Duration(milliseconds: 10),
    verify: (_) {
      expect(tray.showWindowCount, 1);
      expect(connection.state.status, ConnectionStatus.reconnecting);
      expect(tray.isQuit, isTrue);
    },
  );

  group('started at Windows login', () {
    blocTest<TrayBloc, TrayState>(
      'shows the window when the Connect is not paired',
      build: () => TrayBloc(tray, connection, startHidden: true),
      act: (bloc) async {
        bloc.add(const TrayStarted());
        await Future<void>.delayed(Duration.zero);
        connection.add(const ConnectionStarted());
      },
      wait: const Duration(milliseconds: 10),
      verify: (_) => expect(tray.showWindowCount, 1),
    );

    blocTest<TrayBloc, TrayState>(
      'stays in the tray when the Connect is paired',
      build: () {
        connection = ConnectionBloc(FakeConnectionRepository(testCredentials));
        return TrayBloc(tray, connection, startHidden: true);
      },
      act: (bloc) {
        connection.add(const ConnectionStarted());
        bloc.add(const TrayStarted());
      },
      wait: const Duration(milliseconds: 10),
      verify: (_) => expect(tray.showWindowCount, 0),
    );

    blocTest<TrayBloc, TrayState>(
      'leaves the window alone when started normally',
      build: () => TrayBloc(tray, connection),
      act: (bloc) {
        connection.add(const ConnectionStarted());
        bloc.add(const TrayStarted());
      },
      wait: const Duration(milliseconds: 10),
      verify: (_) => expect(tray.showWindowCount, 0),
    );
  });
}
