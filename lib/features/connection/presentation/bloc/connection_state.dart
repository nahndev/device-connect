part of 'connection_bloc.dart';

class ConnectionState extends Equatable {
  const ConnectionState({
    this.status = ConnectionStatus.unpaired,
    this.isLoaded = false,
    this.connectName,
    this.siteName,
    this.customerName,
    this.errorCode,
  });

  final ConnectionStatus status;

  /// False until the saved credentials have been read.
  final bool isLoaded;

  /// Set by pairing.
  final String? connectName;
  final String? siteName;
  final String? customerName;

  /// Why the Connect is not connected, or `DEVICE_REVOKED` after Leaneo unpaired it.
  final String? errorCode;

  bool get isPaired => status != ConnectionStatus.unpaired;

  ConnectionState copyWith({ConnectionStatus? status, String? errorCode}) => ConnectionState(
    status: status ?? this.status,
    isLoaded: isLoaded,
    connectName: connectName,
    siteName: siteName,
    customerName: customerName,
    errorCode: errorCode,
  );

  @override
  List<Object?> get props => [status, isLoaded, connectName, siteName, customerName, errorCode];
}
