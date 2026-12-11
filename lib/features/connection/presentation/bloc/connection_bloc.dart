import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/storage/credentials.dart';
import '../../../../core/storage/credentials_store.dart';
import '../../domain/connection_status.dart';

export '../../domain/connection_status.dart';

part 'connection_event.dart';
part 'connection_state.dart';

class ConnectionBloc extends Bloc<ConnectionEvent, ConnectionState> {
  ConnectionBloc(this._store) : super(const ConnectionState()) {
    on<ConnectionStarted>(_onStarted);
    on<ConnectionPaired>((event, emit) => emit(_paired(event.credentials)));
    on<ConnectionStatusChanged>((event, emit) => emit(state.copyWith(status: event.status)));
    on<ConnectionReconnectRequested>(_onReconnectRequested);
    on<ConnectionUnpaired>(_onUnpaired);
  }

  final CredentialsStore _store;

  Future<void> _onStarted(ConnectionStarted event, Emitter<ConnectionState> emit) async {
    final credentials = await _store.load();
    emit(credentials == null ? const ConnectionState(isLoaded: true) : _paired(credentials));
  }

  // Mercure (step 5) moves a paired Connect to connected.
  ConnectionState _paired(Credentials credentials) => ConnectionState(
    status: ConnectionStatus.reconnecting,
    isLoaded: true,
    connectName: credentials.connectName,
    siteName: credentials.siteName,
    customerName: credentials.customerName,
  );

  // The Mercure reconnect loop is wired in once the Mercure client exists.
  void _onReconnectRequested(ConnectionReconnectRequested event, Emitter<ConnectionState> emit) {
    if (state.isPaired) emit(state.copyWith(status: ConnectionStatus.reconnecting));
  }

  // Calling `DeviceService.unpair` and deleting the key come with step 5.
  Future<void> _onUnpaired(ConnectionUnpaired event, Emitter<ConnectionState> emit) async {
    emit(const ConnectionState(isLoaded: true));
    await _store.clear();
  }
}
