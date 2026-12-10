part of 'tray_bloc.dart';

class TrayState extends Equatable {
  const TrayState({this.status});

  /// Status shown in the tray; null until the tray is ready.
  final ConnectionStatus? status;

  @override
  List<Object?> get props => [status];
}
