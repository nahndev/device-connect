part of 'printer_log_bloc.dart';

sealed class PrinterLogEvent extends Equatable {
  const PrinterLogEvent();

  @override
  List<Object?> get props => [];
}

final class PrinterLogOpened extends PrinterLogEvent {
  const PrinterLogOpened(this.printerId);

  final String printerId;

  @override
  List<Object?> get props => [printerId];
}
