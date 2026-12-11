import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:device_connect/app/app.dart';
import 'package:device_connect/app/home_page.dart';
import 'package:device_connect/core/errors/app_error.dart';
import 'package:device_connect/core/errors/error_codes.dart';

import '../../fakes.dart';
import '../../helpers.dart';

Future<void> _pumpUnpaired(WidgetTester tester, FakePairingRepository pairing) async {
  await tester.pumpWidget(
    App(
      config: testConfig(),
      trayRepository: FakeTrayRepository(),
      printersRepository: FakePrintersRepository(),
      diagnosticsRepository: FakeDiagnosticsRepository(),
      credentialsStore: FakeCredentialsStore(),
      pairingRepository: pairing,
      connectionRepository: FakeConnectionRepository(),
    ),
  );
  await tester.pump();
}

Future<void> _submit(WidgetTester tester, String code) async {
  await tester.enterText(find.byType(TextField), code);
  await tester.tap(find.text('Kết nối'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the spec message for an invalid code', (tester) async {
    final pairing = FakePairingRepository();
    await _pumpUnpaired(tester, pairing);

    await _submit(tester, 'ilo');

    expect(find.text('Mã không hợp lệ hoặc đã được dùng. Hãy xin mã mới từ quản trị viên Leaneo.'), findsOneWidget);
    expect(pairing.codes, isEmpty);
  });

  testWidgets('shows the server error', (tester) async {
    await _pumpUnpaired(tester, FakePairingRepository()..error = const AppError(ErrorCode.pairingRateLimited));

    await _submit(tester, 'ABCDEF123');

    expect(find.text('Bạn đã thử quá nhiều lần. Vui lòng đợi một lát rồi thử lại.'), findsOneWidget);
  });

  testWidgets('opens the home page once paired', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pumpUnpaired(tester, FakePairingRepository());

    await _submit(tester, 'ABCDEF123');

    expect(find.byType(HomePage), findsOneWidget);
    expect(find.text('Quầy lễ tân'), findsOneWidget);
    expect(find.text('Acme'), findsOneWidget);
  });

  testWidgets('pairs through the browser, with a way to cancel while waiting', (tester) async {
    final pairing = FakePairingRepository()..browser = Completer();
    await _pumpUnpaired(tester, pairing);

    await tester.tap(find.text('Kết nối với Leaneo qua trình duyệt'));
    await tester.pump();
    expect(find.text('Đang chờ xác nhận trong trình duyệt…'), findsOneWidget);

    await tester.tap(find.text('Huỷ'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Kết nối với Leaneo qua trình duyệt'), findsOneWidget);
    expect(pairing.browserCount, 1);
  });
}
