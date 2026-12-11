part of 'printer_log_bloc.dart';

class PrinterLogState extends Equatable {
  const PrinterLogState({this.entries = const []});

  /// Newest first.
  final List<PrinterLogEntry> entries;

  @override
  List<Object?> get props => [entries];
}
