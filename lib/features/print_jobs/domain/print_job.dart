import 'package:equatable/equatable.dart';

import 'print_job_status.dart';

class PrintJob extends Equatable {
  const PrintJob({
    required this.id,
    required this.documentName,
    required this.printerName,
    required this.status,
    required this.receivedAt,
    this.attempt = 1,
    this.maxAttempts = 1,
    this.errorCode,
    this.nextAttemptAt,
  });

  final String id;
  final String documentName;
  final String printerName;
  final PrintJobStatus status;
  final DateTime receivedAt;

  /// This attempt, out of [maxAttempts] (spec B6: Leaneo retries a failed job).
  final int attempt;
  final int maxAttempts;

  /// Set when [status] is [PrintJobStatus.failed] or [PrintJobStatus.cancelled].
  final String? errorCode;

  /// When Leaneo prints a failed job again; null when it will not.
  final DateTime? nextAttemptAt;

  /// Failed, and Leaneo will send it again at [nextAttemptAt] unless the retry is cancelled.
  bool get isRetryScheduled => status == PrintJobStatus.failed && nextAttemptAt != null;

  /// [errorCode] and [nextAttemptAt] are cleared unless given.
  PrintJob copyWith({PrintJobStatus? status, String? errorCode, DateTime? nextAttemptAt}) => PrintJob(
    id: id,
    documentName: documentName,
    printerName: printerName,
    status: status ?? this.status,
    receivedAt: receivedAt,
    attempt: attempt,
    maxAttempts: maxAttempts,
    errorCode: errorCode,
    nextAttemptAt: nextAttemptAt,
  );

  @override
  List<Object?> get props => [
    id,
    documentName,
    printerName,
    status,
    receivedAt,
    attempt,
    maxAttempts,
    errorCode,
    nextAttemptAt,
  ];
}
