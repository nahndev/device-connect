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
    connection = ConnectionBloc(FakeCredentialsStore());
  });

  tearDown(() => connection.close());

  blocTest<TrayBloc, TrayState>(
    'shows the current status, then follows connection changes',
    build: () => TrayBloc(tray, connection),
    act: (bloc) async {
      bloc.add(const TrayStarted());
      await Future<void>.delayed(Duration.zero);
      connection.add(const ConnectionStatusChanged(ConnectionStatus.connected));
      await Future<void>.delayed(Duration.zero);
      connection.add(const ConnectionStatusChanged(ConnectionStatus.reconnecting));
    },
    expect: () => const [
      TrayState(status: ConnectionStatus.unpaired),
      TrayState(status: ConnectionStatus.connected),
      TrayState(status: ConnectionStatus.reconnecting),
    ],
    verify: (_) {
      expect(tray.isInitialized, isTrue);
      expect(tray.shownStatuses, [
        ConnectionStatus.unpaired,
        ConnectionStatus.connected,
        ConnectionStatus.reconnecting,
      ]);
    },
  );

  blocTest<TrayBloc, TrayState>(
    'handles the tray menu',
    build: () => TrayBloc(tray, connection),
    seed: () => const TrayState(status: ConnectionStatus.failed),
    act: (bloc) async {
      connection.add(const ConnectionStatusChanged(ConnectionStatus.failed));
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
}
