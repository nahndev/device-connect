import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/errors/error_codes.dart';

part 'pairing_event.dart';
part 'pairing_state.dart';

class PairingBloc extends Bloc<PairingEvent, PairingState> {
  PairingBloc(this._config) : super(const PairingState()) {
    on<PairingCodeSubmitted>(_onCodeSubmitted);
  }

  final AppConfig _config;

  void _onCodeSubmitted(PairingCodeSubmitted event, Emitter<PairingState> emit) {
    final code = event.code.toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
    if (!_isValid(code)) {
      emit(state.copyWith(status: PairingStatus.invalid, code: code, errorCode: ErrorCode.invalidPairingCode));
      return;
    }
    // Device registration (§4.1 stage 2) is wired in once the pairing repository exists.
    emit(state.copyWith(status: PairingStatus.submitting, code: code));
  }

  bool _isValid(String code) =>
      code.length == _config.pairingCodeLength && code.split('').every(_config.pairingCodeAlphabet.contains);
}
