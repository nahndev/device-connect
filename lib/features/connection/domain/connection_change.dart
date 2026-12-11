import 'package:equatable/equatable.dart';

import 'connection_status.dart';

/// A new connection status; [errorCode] tells why it is not `connected`.
class ConnectionChange extends Equatable {
  const ConnectionChange(this.status, {this.errorCode});

  final ConnectionStatus status;
  final String? errorCode;

  @override
  List<Object?> get props => [status, errorCode];
}
