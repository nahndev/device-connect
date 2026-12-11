part of 'pairing_bloc.dart';

enum PairingStatus { initial, invalid, submitting, waitingForBrowser, success, failure }

class PairingState extends Equatable {
  const PairingState({this.status = PairingStatus.initial, this.code = '', this.errorCode, this.credentials});

  final PairingStatus status;

  /// Normalized code: upper case, no separators.
  final String code;
  final String? errorCode;

  /// Set on [PairingStatus.success].
  final Credentials? credentials;

  bool get isBusy => switch (status) {
    PairingStatus.submitting || PairingStatus.waitingForBrowser || PairingStatus.success => true,
    PairingStatus.initial || PairingStatus.invalid || PairingStatus.failure => false,
  };

  PairingState copyWith({PairingStatus? status, String? code, String? errorCode, Credentials? credentials}) =>
      PairingState(
        status: status ?? this.status,
        code: code ?? this.code,
        errorCode: errorCode,
        credentials: credentials ?? this.credentials,
      );

  @override
  List<Object?> get props => [status, code, errorCode, credentials];
}
