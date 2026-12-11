part of 'print_jobs_bloc.dart';

/// Outcome of the last retry cancellation; [serial] tells two identical outcomes apart.
class CancelRetryResult extends Equatable {
  const CancelRetryResult(this.jobId, {required this.serial, this.errorCode});

  final String jobId;
  final String? errorCode;
  final int serial;

  @override
  List<Object?> get props => [jobId, errorCode, serial];
}

class PrintJobsState extends Equatable {
  const PrintJobsState({this.jobs = const [], this.cancellingJobIds = const {}, this.cancelRetryResult});

  final List<PrintJob> jobs;

  /// Jobs whose retry is being cancelled right now.
  final Set<String> cancellingJobIds;
  final CancelRetryResult? cancelRetryResult;

  int get cancelRetrySerial => cancelRetryResult?.serial ?? 0;

  PrintJobsState copyWith({
    List<PrintJob>? jobs,
    Set<String>? cancellingJobIds,
    CancelRetryResult? cancelRetryResult,
  }) => PrintJobsState(
    jobs: jobs ?? this.jobs,
    cancellingJobIds: cancellingJobIds ?? this.cancellingJobIds,
    cancelRetryResult: cancelRetryResult ?? this.cancelRetryResult,
  );

  @override
  List<Object?> get props => [jobs, cancellingJobIds, cancelRetryResult];
}
