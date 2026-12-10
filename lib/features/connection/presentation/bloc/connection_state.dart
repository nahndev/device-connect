part of 'connection_bloc.dart';

class ConnectionState extends Equatable {
  const ConnectionState({this.status = ConnectionStatus.unpaired, this.connectName, this.siteName});

  final ConnectionStatus status;

  /// Set by pairing.
  final String? connectName;
  final String? siteName;

  bool get isPaired => status != ConnectionStatus.unpaired;

  ConnectionState copyWith({ConnectionStatus? status, String? connectName, String? siteName}) => ConnectionState(
    status: status ?? this.status,
    connectName: connectName ?? this.connectName,
    siteName: siteName ?? this.siteName,
  );

  @override
  List<Object?> get props => [status, connectName, siteName];
}
