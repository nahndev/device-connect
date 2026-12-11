import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/app_error.dart';
import '../../../../core/errors/error_codes.dart';
import '../../../../core/storage/credentials.dart';
import '../../domain/pairing_repository.dart';
import '../../pairing_constants.dart';

part 'pairing_event.dart';
part 'pairing_state.dart';

class PairingBloc extends Bloc<PairingEvent, PairingState> {
  PairingBloc(this._repository) : super(const PairingState()) {
    on<PairingCodeSubmitted>(_onCodeSubmitted);
    on<PairingBrowserRequested>(_onBrowserRequested);
    on<PairingBrowserCancelled>((event, emit) => _repository.cancelBrowserPairing());
  }

  final PairingRepository _repository;

  Future<void> _onCodeSubmitted(PairingCodeSubmitted event, Emitter<PairingState> emit) async {
    if (state.isBusy) return;
    final code = event.code.toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
    if (!_isValid(code)) {
      emit(state.copyWith(status: PairingStatus.invalid, code: code, errorCode: ErrorCode.invalidPairingCode));
      return;
    }
    emit(state.copyWith(status: PairingStatus.submitting, code: code));
    try {
      final credentials = await _repository.pairWithCode(code);
      emit(state.copyWith(status: PairingStatus.success, credentials: credentials));
    } on AppError catch (error) {
      emit(state.copyWith(status: PairingStatus.failure, errorCode: error.code));
    }
  }

  Future<void> _onBrowserRequested(PairingBrowserRequested event, Emitter<PairingState> emit) async {
    if (state.isBusy) return;
    emit(const PairingState(status: PairingStatus.waitingForBrowser));
    try {
      final credentials = await _repository.pairWithBrowser();
      emit(PairingState(status: PairingStatus.success, credentials: credentials));
    } on AppError catch (error) {
      emit(
        error.code == ErrorCode.pairingCancelled
            ? const PairingState()
            : PairingState(status: PairingStatus.failure, errorCode: error.code),
      );
    }
  }

  bool _isValid(String code) => code.length == pairingCodeLength && code.split('').every(pairingCodeAlphabet.contains);
}
