import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/app_error.dart';
import '../../../../core/errors/error_codes.dart';
import '../../domain/printer.dart';
import '../../domain/printers_repository.dart';

export '../../domain/printer.dart';
export '../../domain/printer_status.dart';

part 'printers_event.dart';
part 'printers_state.dart';

class PrintersBloc extends Bloc<PrintersEvent, PrintersState> {
  PrintersBloc(this._repository) : super(const PrintersState()) {
    on<PrintersStarted>(_onStarted);
    on<_PrintersUpdated>(
      (event, emit) => emit(state.copyWith(status: PrintersStatus.loaded, printers: event.printers)),
    );
    on<_PrintersFailed>(
      (event, emit) => emit(state.copyWith(status: PrintersStatus.failure, errorCode: event.errorCode)),
    );
    on<PrintersRequested>((event, emit) => _repository.refresh());
    on<PrinterRenamed>(_onRenamed);
    on<PrinterEnabledToggled>((event, emit) => _repository.setEnabled(event.printerId, isEnabled: event.isEnabled));
    on<PrinterTestPageRequested>(_onTestPageRequested);
  }

  final PrintersRepository _repository;
  StreamSubscription<List<Printer>>? _subscription;

  Future<void> _onStarted(PrintersStarted event, Emitter<PrintersState> emit) async {
    emit(state.copyWith(status: PrintersStatus.loading));
    _subscription ??= _repository.printers.listen(
      (printers) => add(_PrintersUpdated(printers)),
      onError: (Object error) => add(_PrintersFailed(error is AppError ? error.code : ErrorCode.printersUnavailable)),
    );
    await _repository.start();
  }

  Future<void> _onRenamed(PrinterRenamed event, Emitter<PrintersState> emit) async {
    final name = event.displayName.trim();
    if (name.isNotEmpty) await _repository.rename(event.printerId, name);
  }

  Future<void> _onTestPageRequested(PrinterTestPageRequested event, Emitter<PrintersState> emit) async {
    if (state.testingPrinterIds.contains(event.printerId)) return;
    emit(state.copyWith(testingPrinterIds: {...state.testingPrinterIds, event.printerId}));
    String? errorCode;
    try {
      await _repository.printTestPage(event.printerId);
    } on AppError catch (error) {
      errorCode = error.code;
    }
    emit(
      state.copyWith(
        testingPrinterIds: {...state.testingPrinterIds}..remove(event.printerId),
        testPageResult: TestPageResult(event.printerId, errorCode: errorCode, serial: state.testPageSerial + 1),
      ),
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
