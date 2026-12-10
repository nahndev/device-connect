part of 'pairing_bloc.dart';

sealed class PairingEvent extends Equatable {
  const PairingEvent();

  @override
  List<Object?> get props => [];
}

final class PairingCodeSubmitted extends PairingEvent {
  const PairingCodeSubmitted(this.code);

  final String code;

  @override
  List<Object?> get props => [code];
}
