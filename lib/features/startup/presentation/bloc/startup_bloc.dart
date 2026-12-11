import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/app_error.dart';
import '../../domain/startup_repository.dart';
import '../../domain/startup_status.dart';

part 'startup_event.dart';
part 'startup_state.dart';

/// "Khởi động cùng Windows" switch (spec A7).
class StartupBloc extends Bloc<StartupEvent, StartupState> {
  StartupBloc(this._repository) : super(const StartupState()) {
    on<StartupLoadRequested>(_onLoadRequested);
    on<StartupToggled>(_onToggled);
    on<StartupSettingsRequested>(_onSettingsRequested);
  }

  final StartupRepository _repository;

  Future<void> _onLoadRequested(StartupLoadRequested event, Emitter<StartupState> emit) =>
      _update(emit, _repository.load);

  Future<void> _onToggled(StartupToggled event, Emitter<StartupState> emit) async {
    emit(state.copyWith(isSaving: true));
    await _update(emit, () => _repository.setEnabled(isEnabled: event.isEnabled));
  }

  Future<void> _onSettingsRequested(StartupSettingsRequested event, Emitter<StartupState> emit) async {
    try {
      await _repository.openSystemSettings();
    } on AppError catch (error) {
      emit(state.copyWith(errorCode: error.code));
    }
  }

  Future<void> _update(Emitter<StartupState> emit, Future<StartupStatus> Function() call) async {
    try {
      emit(StartupState(status: await call()));
    } on AppError catch (error) {
      emit(state.copyWith(isSaving: false, errorCode: error.code));
    }
  }
}
