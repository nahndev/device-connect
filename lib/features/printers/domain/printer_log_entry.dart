import 'package:equatable/equatable.dart';

enum PrinterLogKind { testPage, job, statusChanged, configChanged }

/// One line of a printer's log (spec A6). [errorCode] is set on failure; [detail] is the document name for a job
/// and the `PrinterStatus` name for a status change.
class PrinterLogEntry extends Equatable {
  const PrinterLogEntry({required this.time, required this.kind, this.detail, this.errorCode});

  final DateTime time;
  final PrinterLogKind kind;
  final String? detail;
  final String? errorCode;

  @override
  List<Object?> get props => [time, kind, detail, errorCode];
}
