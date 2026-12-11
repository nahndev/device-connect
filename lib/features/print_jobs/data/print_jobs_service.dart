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

  /// 409 = the job was cancelled in Leaneo ([ErrorCode.jobCancelled]).
  Future<void> reportStatus(String jobId, PrintJobStatus status, {String? errorCode, String? message}) =>
      _api.post<void>(
        '/jobs/$jobId/status',
        data: {'status': status.name, 'errorCode': ?errorCode, 'message': ?message},
        errors: const {409: ErrorCode.jobCancelled},
      );
}
