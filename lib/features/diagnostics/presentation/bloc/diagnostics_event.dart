part of 'diagnostics_bloc.dart';

sealed class DiagnosticsEvent extends Equatable {
  const DiagnosticsEvent();

  @override
  List<Object?> get props => [];
}

final class DiagnosticsConnectionCheckRequested extends DiagnosticsEvent {
  const DiagnosticsConnectionCheckRequested();
}
