part of 'connection_bloc.dart';

sealed class ConnectionEvent extends Equatable {
  const ConnectionEvent();

  @override
  List<Object?> get props => [];
}

final class ConnectionStatusChanged extends ConnectionEvent {
  const ConnectionStatusChanged(this.status);

  final ConnectionStatus status;

  @override
  List<Object?> get props => [status];
}

final class ConnectionReconnectRequested extends ConnectionEvent {
  const ConnectionReconnectRequested();
}

final class ConnectionUnpaired extends ConnectionEvent {
  const ConnectionUnpaired();
}
