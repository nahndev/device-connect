import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/app_error.dart';
import '../../domain/diagnostics_repository.dart';

part 'diagnostics_event.dart';
part 'diagnostics_state.dart';

class DiagnosticsBloc extends Bloc<DiagnosticsEvent, DiagnosticsState> {
  DiagnosticsBloc(this._repository) : super(const DiagnosticsState()) {
    on<DiagnosticsConnectionCheckRequested>(_onConnectionCheckRequested);
  }

  final DiagnosticsRepository _repository;

  Future<void> _onConnectionCheckRequested(
    DiagnosticsConnectionCheckRequested event,
    Emitter<DiagnosticsState> emit,
  ) async {
    emit(const DiagnosticsState(status: DiagnosticsStatus.checking));
    try {
      await _repository.checkConnection();
      emit(const DiagnosticsState(status: DiagnosticsStatus.success));
    } on AppError catch (error) {
      emit(DiagnosticsState(status: DiagnosticsStatus.failure, errorCode: error.code));
    }
  }
}
