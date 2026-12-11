import 'package:bloc_test/bloc_test.dart';
import 'package:device_connect/core/errors/app_error.dart';
import 'package:device_connect/core/errors/error_codes.dart';
import 'package:device_connect/features/startup/domain/startup_status.dart';
import 'package:device_connect/features/startup/presentation/bloc/startup_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fakes.dart';

void main() {
  blocTest<StartupBloc, StartupState>(
    'loads the status',
    build: () => StartupBloc(FakeStartupRepository(StartupStatus.disabledByUser)),
    act: (bloc) => bloc.add(const StartupLoadRequested()),
    expect: () => const [StartupState(status: StartupStatus.disabledByUser)],
  );

  blocTest<StartupBloc, StartupState>(
    'turns it off',
    build: () => StartupBloc(FakeStartupRepository()),
    seed: () => const StartupState(status: StartupStatus.enabled),
    act: (bloc) => bloc.add(const StartupToggled(isEnabled: false)),
    expect: () => const [
      StartupState(status: StartupStatus.enabled, isSaving: true),
      StartupState(status: StartupStatus.disabled),
    ],
  );

  blocTest<StartupBloc, StartupState>(
    'keeps the status and reports a failure',
    build: () => StartupBloc(FakeStartupRepository()..error = const AppError(ErrorCode.startupFailed)),
    seed: () => const StartupState(status: StartupStatus.disabled),
    act: (bloc) => bloc.add(const StartupToggled(isEnabled: true)),
    expect: () => const [
      StartupState(status: StartupStatus.disabled, isSaving: true),
      StartupState(status: StartupStatus.disabled, errorCode: ErrorCode.startupFailed),
    ],
  );

  final repository = FakeStartupRepository(StartupStatus.disabledByUser);
  blocTest<StartupBloc, StartupState>(
    'opens Windows startup settings',
    build: () => StartupBloc(repository),
    act: (bloc) => bloc.add(const StartupSettingsRequested()),
    expect: () => const <StartupState>[],
    verify: (_) => expect(repository.settingsOpenCount, 1),
  );
}
