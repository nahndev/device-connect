part of 'diagnostics_bloc.dart';

enum DiagnosticsStatus { initial, checking, success, failure }

class DiagnosticsState extends Equatable {
  const DiagnosticsState({this.status = DiagnosticsStatus.initial, this.errorCode});

  final DiagnosticsStatus status;
  final String? errorCode;

  @override
  List<Object?> get props => [status, errorCode];
}
