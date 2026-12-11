import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/error_codes.dart';
import '../../pairing_constants.dart';

part 'pairing_event.dart';
part 'pairing_state.dart';

class PairingBloc extends Bloc<PairingEvent, PairingState> {
  PairingBloc() : super(const PairingState()) {
    on<PairingCodeSubmitted>(_onCodeSubmitted);
  }

  void _onCodeSubmitted(PairingCodeSubmitted event, Emitter<PairingState> emit) {
    final code = event.code.toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
    if (!_isValid(code)) {
      emit(state.copyWith(status: PairingStatus.invalid, code: code, errorCode: ErrorCode.invalidPairingCode));
      return;
    }
    // Device registration (§4.1 stage 2) is wired in once the pairing repository exists.
    emit(state.copyWith(status: PairingStatus.submitting, code: code));
  }

  bool _isValid(String code) => code.length == pairingCodeLength && code.split('').every(pairingCodeAlphabet.contains);
}
