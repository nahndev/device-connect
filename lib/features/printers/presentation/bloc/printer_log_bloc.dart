import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/printer_log.dart';
import '../../domain/printer_log_entry.dart';

export '../../domain/printer_log_entry.dart';

part 'printer_log_event.dart';
part 'printer_log_state.dart';

/// One printer's log, for the log dialog.
class PrinterLogBloc extends Bloc<PrinterLogEvent, PrinterLogState> {
  PrinterLogBloc(this._log) : super(const PrinterLogState()) {
    on<PrinterLogOpened>(
      (event, emit) =>
          emit.forEach(_log.watch(event.printerId), onData: (entries) => PrinterLogState(entries: entries)),
    );
  }

  final PrinterLog _log;
}
