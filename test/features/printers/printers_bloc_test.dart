import 'package:bloc_test/bloc_test.dart';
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

void main() {
  blocTest<PrintersBloc, PrintersState>(
    'loads printers',
    build: () => PrintersBloc(FakePrintersRepository([_printer])),
    act: (bloc) => bloc.add(const PrintersRequested()),
    expect: () => const [
      PrintersState(status: PrintersStatus.loading),
      PrintersState(status: PrintersStatus.loaded, printers: [_printer]),
    ],
  );

  blocTest<PrintersBloc, PrintersState>(
    'keeps the error code when Windows printers cannot be read',
    build: () => PrintersBloc(FakePrintersRepository()..error = const AppError(ErrorCode.printersUnavailable)),
    act: (bloc) => bloc.add(const PrintersRequested()),
    expect: () => const [
      PrintersState(status: PrintersStatus.loading),
      PrintersState(status: PrintersStatus.failure, errorCode: ErrorCode.printersUnavailable),
    ],
  );

  blocTest<PrintersBloc, PrintersState>(
    'renames with a trimmed display name and ignores blank names',
    build: () => PrintersBloc(FakePrintersRepository([_printer])),
    act: (bloc) => bloc
      ..add(const PrinterRenamed('usb-1', '  '))
      ..add(const PrinterRenamed('usb-1', ' Accueil ')),
    expect: () => [
      PrintersState(
        status: PrintersStatus.loaded,
        printers: [_printer.copyWith(displayName: 'Accueil')],
      ),
    ],
  );

  blocTest<PrintersBloc, PrintersState>(
    'disables a printer',
    build: () => PrintersBloc(FakePrintersRepository([_printer])),
    act: (bloc) => bloc.add(const PrinterEnabledToggled('usb-1', isEnabled: false)),
    expect: () => [
      PrintersState(status: PrintersStatus.loaded, printers: [_printer.copyWith(isEnabled: false)]),
    ],
  );
}
