part of 'tray_bloc.dart';

sealed class TrayEvent extends Equatable {
  const TrayEvent();

  @override
  List<Object?> get props => [];
}

final class TrayStarted extends TrayEvent {
  const TrayStarted();
}

final class TrayStatusChanged extends TrayEvent {
  const TrayStatusChanged(this.status);

  final ConnectionStatus status;

  @override
  List<Object?> get props => [status];
}

final class TrayActionSelected extends TrayEvent {
  const TrayActionSelected(this.action);

  final TrayAction action;

  @override
  List<Object?> get props => [action];
}
