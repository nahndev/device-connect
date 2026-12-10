import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/connection_status.dart';

export '../../domain/connection_status.dart';

part 'connection_event.dart';
part 'connection_state.dart';

class ConnectionBloc extends Bloc<ConnectionEvent, ConnectionState> {
  ConnectionBloc() : super(const ConnectionState()) {
    on<ConnectionStatusChanged>((event, emit) => emit(state.copyWith(status: event.status)));
    on<ConnectionReconnectRequested>(_onReconnectRequested);
    on<ConnectionUnpaired>((event, emit) => emit(const ConnectionState()));
  }

  // The Mercure reconnect loop is wired in once the Mercure client exists.
  void _onReconnectRequested(ConnectionReconnectRequested event, Emitter<ConnectionState> emit) {
    if (state.isPaired) emit(state.copyWith(status: ConnectionStatus.reconnecting));
  }
}
