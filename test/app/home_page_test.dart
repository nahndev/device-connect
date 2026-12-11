import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:device_connect/app/app.dart';
import 'package:device_connect/app/home_page.dart';
import 'package:device_connect/core/errors/error_codes.dart';
import 'package:device_connect/features/connection/presentation/bloc/connection_bloc.dart';
import 'package:device_connect/features/print_jobs/presentation/bloc/print_jobs_bloc.dart';
import 'package:device_connect/features/printers/domain/printer.dart';
import 'package:device_connect/features/printers/domain/printer_status.dart';

import '../fakes.dart';
import '../helpers.dart';

const _printer = Printer(id: 'usb-1', windowsName: 'HP LaserJet', displayName: 'Accueil', status: PrinterStatus.ready);

Future<void> _pumpPaired(
  WidgetTester tester, {
  FakeDiagnosticsRepository? diagnostics,
  FakePrintersRepository? printers,
  FakePrintJobsRepository? printJobs,
}) async {
  tester.view.physicalSize = const Size(1200, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    App(
      config: testConfig(),
      trayRepository: FakeTrayRepository(),
      printersRepository: printers ?? FakePrintersRepository([_printer]),
      diagnosticsRepository: diagnostics ?? FakeDiagnosticsRepository(),
      credentialsStore: FakeCredentialsStore(testCredentials),
      connectionRepository: FakeConnectionRepository(testCredentials),
      printJobsRepository: printJobs,
      startupRepository: FakeStartupRepository(),
    ),
  );
  final context = tester.element(find.byType(MaterialApp));
  context.read<ConnectionBloc>().add(const ConnectionStatusChanged(ConnectionStatus.connected));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows status, printers and an empty job list', (tester) async {
    await _pumpPaired(tester);

    expect(find.byType(HomePage), findsOneWidget);
    expect(find.text('Đã kết nối'), findsOneWidget);
    expect(find.text('Accueil'), findsOneWidget);
    expect(find.text('Windows: HP LaserJet'), findsOneWidget);
    expect(find.text('Chưa có lệnh in nào.'), findsOneWidget);
  });

  testWidgets('lists recent jobs', (tester) async {
    await _pumpPaired(tester);
    tester
        .element(find.byType(HomePage))
        .read<PrintJobsBloc>()
        .add(
          PrintJobUpdated(
            PrintJob(
              id: 'j1',
              documentName: 'Facture.pdf',
              printerName: 'Accueil',
              status: PrintJobStatus.printed,
              receivedAt: DateTime(2026, 12, 10, 9),
            ),
          ),
        );
    await tester.pumpAndSettle();

    expect(find.text('Facture.pdf'), findsOneWidget);
    expect(find.text('Đã in'), findsOneWidget);
  });

  testWidgets('checks the connection', (tester) async {
    await _pumpPaired(tester);

    await tester.tap(find.text('Kiểm tra kết nối'));
    await tester.pumpAndSettle();

    expect(find.text('Kết nối tới Leaneo bình thường.'), findsOneWidget);
  });

  testWidgets('unpairs after confirmation', (tester) async {
    await _pumpPaired(tester);

    await tester.tap(find.text('Huỷ ghép nối'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Huỷ ghép nối'));
    await tester.pumpAndSettle();

    expect(find.text('Kết nối với Leaneo'), findsOneWidget);
  });

  testWidgets('prints a test page from the printer menu', (tester) async {
    final printers = FakePrintersRepository([_printer]);
    await _pumpPaired(tester, printers: printers);

    await tester.tap(find.byTooltip('Thao tác'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('In thử'));
    await tester.pumpAndSettle();

    expect(printers.testPagePrinterIds, ['usb-1']);
    expect(find.text('Đã gửi trang in thử tới Accueil.'), findsOneWidget);
  });

  testWidgets('opens the printer log', (tester) async {
    await _pumpPaired(tester);

    await tester.tap(find.byTooltip('Thao tác'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xem log'));
    await tester.pumpAndSettle();

    expect(find.text('Log: Accueil'), findsOneWidget);
    expect(find.text('Chưa có hoạt động nào.'), findsOneWidget);
  });

  testWidgets('shows when a failed job is printed again and cancels the retry', (tester) async {
    final printJobs = FakePrintJobsRepository();
    await _pumpPaired(tester, printJobs: printJobs);
    printJobs.updatesController.add(
      PrintJob(
        id: 'j1',
        documentName: 'Facture.pdf',
        printerName: 'Accueil',
        status: PrintJobStatus.failed,
        receivedAt: DateTime(2026, 12, 10, 9),
        maxAttempts: 3,
        errorCode: ErrorCode.printFailed,
        nextAttemptAt: DateTime(2026, 12, 10, 9, 0, 30),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Chờ in lại'), findsOneWidget);
    expect(find.textContaining('In lại lúc 09:00:30 (lần 2/3)'), findsOneWidget);

    await tester.tap(find.text('Huỷ in lại'));
    await tester.pumpAndSettle();

    expect(printJobs.cancelledRetries, ['j1']);
    expect(find.text('Đã huỷ'), findsOneWidget);
    expect(find.text('Huỷ in lại'), findsNothing);
    expect(find.text('Đã huỷ in lại.'), findsOneWidget);
  });
}
