import 'package:equatable/equatable.dart';

import 'print_job_status.dart';

class PrintJob extends Equatable {
  const PrintJob({
    required this.id,
    required this.documentName,
    required this.printerName,
    required this.status,
    required this.receivedAt,
    this.errorCode,
  });

  final String id;
  final String documentName;
  final String printerName;
  final PrintJobStatus status;
  final DateTime receivedAt;

  /// Set when [status] is [PrintJobStatus.failed] or [PrintJobStatus.cancelled].
  final String? errorCode;

  PrintJob copyWith({PrintJobStatus? status, String? errorCode}) => PrintJob(
    id: id,
    documentName: documentName,
    printerName: printerName,
    status: status ?? this.status,
    receivedAt: receivedAt,
    errorCode: errorCode,
  );

  @override
  List<Object?> get props => [id, documentName, printerName, status, receivedAt, errorCode];
}
