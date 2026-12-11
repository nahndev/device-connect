part of 'connection_bloc.dart';

sealed class ConnectionEvent extends Equatable {
  const ConnectionEvent();

  @override
  List<Object?> get props => [];
}

/// Reads the saved credentials at startup.
final class ConnectionStarted extends ConnectionEvent {
  const ConnectionStarted();
}

final class ConnectionPaired extends ConnectionEvent {
  const ConnectionPaired(this.credentials);

  final Credentials credentials;

  @override
  List<Object?> get props => [credentials];
}

final class ConnectionStatusChanged extends ConnectionEvent {
  const ConnectionStatusChanged(this.status, {this.errorCode});

  final ConnectionStatus status;
  final String? errorCode;

  @override
  List<Object?> get props => [status, errorCode];
}

final class ConnectionReconnectRequested extends ConnectionEvent {
  const ConnectionReconnectRequested();
}

final class ConnectionUnpaired extends ConnectionEvent {
  const ConnectionUnpaired();
}
