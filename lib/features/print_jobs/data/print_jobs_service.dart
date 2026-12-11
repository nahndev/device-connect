import '../../../core/errors/error_codes.dart';
import '../../../core/network/api_client.dart';
import '../domain/print_job_status.dart';

/// Print job API (spec §4.2). Job ids are UUIDs.
class PrintJobsService {
  const PrintJobsService(this._api);

  final ApiClient _api;

  /// Ids of jobs still waiting for this Connect, fetched after each reconnect.
  Future<List<String>> pendingJobIds() async =>
      switch (await _api.get<Map<String, Object?>>('/jobs', queryParameters: {'status': 'pending'})) {
        {'jobs': final List<Object?> jobs} => [
          for (final job in jobs)
            if (job case {'id': final String id}) id,
        ],
        _ => const [],
      };

  /// `{id, documentName, printerId, printerName, fileUrl, sha256, attempt, maxAttempts}`.
  Future<Map<String, Object?>> jobDetail(String jobId) => _api.get<Map<String, Object?>>('/jobs/$jobId');

  /// 409 = the job was cancelled in Leaneo ([ErrorCode.jobCancelled]). For `failed`, Leaneo answers
  /// `{nextAttemptAt}`: when it sends the job again, null after the last attempt; returned in local time.
  Future<DateTime?> reportStatus(String jobId, PrintJobStatus status, {String? errorCode, String? message}) async =>
      switch (await _api.post<Object?>(
        '/jobs/$jobId/status',
        data: {'status': status.name, 'errorCode': ?errorCode, 'message': ?message},
        errors: const {409: ErrorCode.jobCancelled},
      )) {
        {'nextAttemptAt': final String nextAttemptAt} => DateTime.tryParse(nextAttemptAt)?.toLocal(),
        _ => null,
      };

  /// Cancels the job in Leaneo, which then stops retrying it. 409 = it is being printed again or already printed
  /// ([ErrorCode.jobNotCancellable]).
  Future<void> cancel(String jobId) =>
      _api.post<void>('/jobs/$jobId/cancel', errors: const {409: ErrorCode.jobNotCancellable});
}
