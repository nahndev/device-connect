import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/storage/credentials.dart';
import '../../domain/connection_repository.dart';
import '../../domain/connection_status.dart';

export '../../domain/connection_status.dart';

part 'connection_event.dart';
part 'connection_state.dart';

class ConnectionBloc extends Bloc<ConnectionEvent, ConnectionState> {
  ConnectionBloc(this._repository) : super(const ConnectionState()) {
    on<ConnectionStarted>(_onStarted);
    on<ConnectionPaired>((event, emit) => _connect(event.credentials, emit));
    on<ConnectionStatusChanged>(_onStatusChanged);
    on<ConnectionReconnectRequested>(_onReconnectRequested);
    on<ConnectionUnpaired>(_onUnpaired);
    _subscription = _repository.changes.listen(
      (change) => add(ConnectionStatusChanged(change.status, errorCode: change.errorCode)),
    );
  }

  final ConnectionRepository _repository;
  late final StreamSubscription<Object> _subscription;

  Future<void> _onStarted(ConnectionStarted event, Emitter<ConnectionState> emit) async {
    final credentials = await _repository.loadCredentials();
    if (credentials == null) return emit(const ConnectionState(isLoaded: true));
    _connect(credentials, emit);
  }

  void _connect(Credentials credentials, Emitter<ConnectionState> emit) {
    emit(
      ConnectionState(
        status: ConnectionStatus.reconnecting,
        isLoaded: true,
        connectName: credentials.connectName,
        siteName: credentials.siteName,
        customerName: credentials.customerName,
      ),
    );
    _repository.start();
  }

  void _onStatusChanged(ConnectionStatusChanged event, Emitter<ConnectionState> emit) {
    if (event.status == ConnectionStatus.unpaired) {
      return emit(ConnectionState(isLoaded: true, errorCode: event.errorCode));
    }
    if (state.isPaired) emit(state.copyWith(status: event.status, errorCode: event.errorCode));
  }

  void _onReconnectRequested(ConnectionReconnectRequested event, Emitter<ConnectionState> emit) {
    if (!state.isPaired) return;
    emit(state.copyWith(status: ConnectionStatus.reconnecting));
    _repository.reconnect();
  }

  Future<void> _onUnpaired(ConnectionUnpaired event, Emitter<ConnectionState> emit) async {
    emit(const ConnectionState(isLoaded: true));
    await _repository.unpair();
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
