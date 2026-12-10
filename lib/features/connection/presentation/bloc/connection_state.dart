part of 'connection_bloc.dart';

/// Tray icon colors (A3): connected = green, reconnecting = orange, failed = red.
enum ConnectionStatus { unpaired, connected, reconnecting, failed }

class ConnectionState extends Equatable {
  const ConnectionState({this.status = ConnectionStatus.unpaired});

  final ConnectionStatus status;

  bool get isPaired => status != ConnectionStatus.unpaired;

  ConnectionState copyWith({ConnectionStatus? status}) => ConnectionState(status: status ?? this.status);

  @override
  List<Object?> get props => [status];
}
