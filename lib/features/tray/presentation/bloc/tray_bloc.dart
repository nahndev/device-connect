import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../connection/presentation/bloc/connection_bloc.dart';
import '../../domain/tray_action.dart';
import '../../domain/tray_repository.dart';

part 'tray_event.dart';
part 'tray_state.dart';

/// Mirrors the connection status in the tray icon and handles the tray menu.
class TrayBloc extends Bloc<TrayEvent, TrayState> {
  TrayBloc(this._repository, this._connectionBloc) : super(const TrayState()) {
    on<TrayStarted>(_onStarted);
    on<TrayStatusChanged>(_onStatusChanged);
    on<TrayActionSelected>(_onActionSelected);
  }

  final TrayRepository _repository;
  final ConnectionBloc _connectionBloc;
  final _subscriptions = <StreamSubscription<Object>>[];

  Future<void> _onStarted(TrayStarted event, Emitter<TrayState> emit) async {
    await _repository.init();
    await _show(_connectionBloc.state.status, emit);
    _subscriptions
      ..add(_connectionBloc.stream.map((s) => s.status).distinct().listen((s) => add(TrayStatusChanged(s))))
      ..add(_repository.actions.listen((a) => add(TrayActionSelected(a))));
  }

  Future<void> _onStatusChanged(TrayStatusChanged event, Emitter<TrayState> emit) => _show(event.status, emit);

  Future<void> _show(ConnectionStatus status, Emitter<TrayState> emit) async {
    await _repository.showStatus(status);
    emit(TrayState(status: status));
  }

  Future<void> _onActionSelected(TrayActionSelected event, Emitter<TrayState> emit) async {
    switch (event.action) {
      case TrayAction.open:
        await _repository.showWindow();
      case TrayAction.reconnect:
        _connectionBloc.add(const ConnectionReconnectRequested());
      case TrayAction.quit:
        await _repository.quit();
    }
  }

  @override
  Future<void> close() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _repository.dispose();
    return super.close();
  }
}
