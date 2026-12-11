part of 'startup_bloc.dart';

class StartupState extends Equatable {
  const StartupState({this.status, this.isSaving = false, this.errorCode});

  /// Null until loaded.
  final StartupStatus? status;
  final bool isSaving;
  final String? errorCode;

  StartupState copyWith({bool? isSaving, String? errorCode}) =>
      StartupState(status: status, isSaving: isSaving ?? this.isSaving, errorCode: errorCode);

  @override
  List<Object?> get props => [status, isSaving, errorCode];
}
