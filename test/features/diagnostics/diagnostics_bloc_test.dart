import 'package:bloc_test/bloc_test.dart';
import 'package:device_connect/core/errors/app_error.dart';
import 'package:device_connect/core/errors/error_codes.dart';
import 'package:device_connect/features/diagnostics/presentation/bloc/diagnostics_bloc.dart';

import '../../fakes.dart';

void main() {
  blocTest<DiagnosticsBloc, DiagnosticsState>(
    'reports success',
    build: () => DiagnosticsBloc(FakeDiagnosticsRepository()),
    act: (bloc) => bloc.add(const DiagnosticsConnectionCheckRequested()),
    expect: () => const [
      DiagnosticsState(status: DiagnosticsStatus.checking),
      DiagnosticsState(status: DiagnosticsStatus.success),
    ],
  );

  blocTest<DiagnosticsBloc, DiagnosticsState>(
    'reports the cause',
    build: () => DiagnosticsBloc(FakeDiagnosticsRepository()..error = const AppError(ErrorCode.noNetwork)),
    act: (bloc) => bloc.add(const DiagnosticsConnectionCheckRequested()),
    expect: () => const [
      DiagnosticsState(status: DiagnosticsStatus.checking),
      DiagnosticsState(status: DiagnosticsStatus.failure, errorCode: ErrorCode.noNetwork),
    ],
  );
}
