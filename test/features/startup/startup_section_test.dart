import 'package:device_connect/features/startup/domain/startup_repository.dart';
import 'package:device_connect/features/startup/domain/startup_status.dart';
import 'package:device_connect/features/startup/presentation/view/startup_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fakes.dart';

Future<void> _pump(WidgetTester tester, FakeStartupRepository repository) async {
  await tester.pumpWidget(
    RepositoryProvider<StartupRepository>.value(
      value: repository,
      child: const MaterialApp(home: Scaffold(body: StartupSection())),
    ),
  );
  await tester.pumpAndSettle();
}

bool _switchValue(WidgetTester tester) => tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value;

void main() {
  testWidgets('turns start with Windows off', (tester) async {
    final repository = FakeStartupRepository();
    await _pump(tester, repository);
    expect(_switchValue(tester), isTrue);

    await tester.tap(find.text('Khởi động cùng Windows'));
    await tester.pumpAndSettle();

    expect(repository.status, StartupStatus.disabled);
    expect(_switchValue(tester), isFalse);
  });

  testWidgets('points to Windows settings when the user turned it off there', (tester) async {
    final repository = FakeStartupRepository(StartupStatus.disabledByUser);
    await _pump(tester, repository);

    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged, isNull);
    await tester.tap(find.text('Mở cài đặt khởi động của Windows'));
    await tester.pumpAndSettle();

    expect(repository.settingsOpenCount, 1);
  });

  testWidgets('is disabled outside the MSIX package', (tester) async {
    await _pump(tester, FakeStartupRepository(StartupStatus.unavailable));

    expect(find.text('Chỉ có ở bản cài từ Microsoft Store.'), findsOneWidget);
    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged, isNull);
  });
}
