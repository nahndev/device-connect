import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/app_error.dart';
import '../../domain/printer.dart';
import '../../domain/printers_repository.dart';

export '../../domain/printer.dart';
export '../../domain/printer_status.dart';

part 'printers_event.dart';
part 'printers_state.dart';

class PrintersBloc extends Bloc<PrintersEvent, PrintersState> {
  PrintersBloc(this._repository) : super(const PrintersState()) {
    on<PrintersRequested>(_onRequested);
    on<PrinterRenamed>(_onRenamed);
    on<PrinterEnabledToggled>(_onEnabledToggled);
  }

  final PrintersRepository _repository;

  Future<void> _onRequested(PrintersRequested event, Emitter<PrintersState> emit) async {
    emit(state.copyWith(status: PrintersStatus.loading));
    await _load(emit);
  }

  Future<void> _onRenamed(PrinterRenamed event, Emitter<PrintersState> emit) async {
    final name = event.displayName.trim();
    if (name.isEmpty) return;
    await _repository.rename(event.printerId, name);
    await _load(emit);
  }

  Future<void> _onEnabledToggled(PrinterEnabledToggled event, Emitter<PrintersState> emit) async {
    await _repository.setEnabled(event.printerId, isEnabled: event.isEnabled);
    await _load(emit);
  }

  Future<void> _load(Emitter<PrintersState> emit) async {
    try {
      final printers = await _repository.listPrinters();
      emit(PrintersState(status: PrintersStatus.loaded, printers: printers));
    } on AppError catch (error) {
      emit(state.copyWith(status: PrintersStatus.failure, errorCode: error.code));
    }
  }
}
