import 'package:flutter_test/flutter_test.dart';
import 'package:device_connect/app/app.dart';
import 'package:device_connect/features/connection/domain/connection_status.dart';

import 'fakes.dart';
import 'helpers.dart';

void main() {
  testWidgets('shows the pairing screen and a red tray icon when not paired', (tester) async {
    final tray = FakeTrayRepository();
    await tester.pumpWidget(
      App(
        config: testConfig(),
        trayRepository: tray,
        printersRepository: FakePrintersRepository(),
        credentialsStore: FakeCredentialsStore(),
        connectionRepository: FakeConnectionRepository(),
      ),
    );
    await tester.pump();

    expect(find.text('Kết nối với Leaneo'), findsOneWidget);
    expect(find.text('Mã ghép nối'), findsOneWidget);
    expect(tray.isInitialized, isTrue);
    expect(tray.shownStatuses, [ConnectionStatus.unpaired]);
  });
}
