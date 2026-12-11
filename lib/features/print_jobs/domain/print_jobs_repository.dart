import '../../../core/errors/error_codes.dart';
import 'print_job.dart';

/// Receives jobs from Leaneo and prints them one at a time (spec A5, §4.2).
abstract interface class PrintJobsRepository {
  /// Each job as it is received and each time its status changes.
  Stream<PrintJob> get updates;

  /// Listens to `job.created` and fetches the pending jobs after each (re)connection.
  void start();

  /// Cancels the job in Leaneo so it is not printed again ([PrintJob.isRetryScheduled]); [updates] then gets it
  /// as cancelled. Throws [ErrorCode.jobNotCancellable] when the retry already started.
  Future<void> cancelRetry(PrintJob job);

  Future<void> dispose();
}
