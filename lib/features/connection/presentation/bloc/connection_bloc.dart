import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'connection_event.dart';
part 'connection_state.dart';

class ConnectionBloc extends Bloc<ConnectionEvent, ConnectionState> {
  ConnectionBloc() : super(const ConnectionState()) {
    on<ConnectionStatusChanged>((event, emit) => emit(state.copyWith(status: event.status)));
    on<ConnectionUnpaired>((event, emit) => emit(const ConnectionState()));
  }
}
