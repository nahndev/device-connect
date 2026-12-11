import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:device_connect/core/errors/app_error.dart';
import 'package:device_connect/core/errors/error_codes.dart';
import 'package:device_connect/features/printers/presentation/bloc/printers_bloc.dart';

import '../../fakes.dart';

const _printer = Printer(
  id: 'usb-1',
  windowsName: 'HP LaserJet',
  displayName: 'HP LaserJet',
  status: PrinterStatus.ready,
);

const _loaded = PrintersState(status: PrintersStatus.loaded, printers: [_printer]);

void main() {
  late FakePrintersRepository repository;

  setUp(() => repository = FakePrintersRepository([_printer]));

  blocTest<PrintersBloc, PrintersState>(
    'loads printers, then follows the repository',
    build: () => PrintersBloc(repository),
    act: (bloc) async {
      bloc.add(const PrintersStarted());
      await Future<void>.delayed(Duration.zero);
      repository.list = [_printer.copyWith(status: PrinterStatus.offline)];
      await repository.refresh();
    },
    expect: () => [
      const PrintersState(status: PrintersStatus.loading),
      _loaded,
      PrintersState(
        status: PrintersStatus.loaded,
        printers: [_printer.copyWith(status: PrinterStatus.offline)],
      ),
    ],
  );

  blocTest<PrintersBloc, PrintersState>(
    'keeps the error code when Windows printers cannot be read',
    build: () => PrintersBloc(repository..error = const AppError(ErrorCode.printersUnavailable)),
    act: (bloc) => bloc.add(const PrintersStarted()),
    expect: () => const [
      PrintersState(status: PrintersStatus.loading),
      PrintersState(status: PrintersStatus.failure, errorCode: ErrorCode.printersUnavailable),
    ],
  );

  blocTest<PrintersBloc, PrintersState>(
    'renames with a trimmed display name and ignores blank names',
    build: () => PrintersBloc(repository),
    seed: () => _loaded,
    act: (bloc) async {
      bloc.add(const PrintersStarted());
      await Future<void>.delayed(Duration.zero);
      bloc
        ..add(const PrinterRenamed('usb-1', '  '))
        ..add(const PrinterRenamed('usb-1', ' Accueil '));
    },
    skip: 2,
    expect: () => [
      PrintersState(
        status: PrintersStatus.loaded,
        printers: [_printer.copyWith(displayName: 'Accueil')],
      ),
    ],
  );

  blocTest<PrintersBloc, PrintersState>(
    'disables a printer',
    build: () => PrintersBloc(repository),
    act: (bloc) async {
      bloc.add(const PrintersStarted());
      await Future<void>.delayed(Duration.zero);
      bloc.add(const PrinterEnabledToggled('usb-1', isEnabled: false));
    },
    skip: 2,
    expect: () => [
      PrintersState(status: PrintersStatus.loaded, printers: [_printer.copyWith(isEnabled: false)]),
    ],
  );

  blocTest<PrintersBloc, PrintersState>(
    'prints a test page and reports the result',
    build: () => PrintersBloc(repository),
    seed: () => _loaded,
    act: (bloc) => bloc.add(const PrinterTestPageRequested('usb-1')),
    expect: () => const [
      PrintersState(status: PrintersStatus.loaded, printers: [_printer], testingPrinterIds: {'usb-1'}),
      PrintersState(
        status: PrintersStatus.loaded,
        printers: [_printer],
        testPageResult: TestPageResult('usb-1', serial: 1),
      ),
    ],
    verify: (_) => expect(repository.testPagePrinterIds, ['usb-1']),
  );

  blocTest<PrintersBloc, PrintersState>(
    'reports a failed test page',
    build: () => PrintersBloc(repository..testPageError = const AppError(ErrorCode.printerNotFound)),
    seed: () => _loaded,
    act: (bloc) => bloc.add(const PrinterTestPageRequested('usb-1')),
    skip: 1,
    expect: () => const [
      PrintersState(
        status: PrintersStatus.loaded,
        printers: [_printer],
        testPageResult: TestPageResult('usb-1', serial: 1, errorCode: ErrorCode.printerNotFound),
      ),
    ],
  );
}
