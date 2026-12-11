import 'package:flutter_test/flutter_test.dart';
import 'package:device_connect/core/errors/error_codes.dart';
import 'package:device_connect/core/errors/app_error.dart';
import 'package:device_connect/features/print_jobs/data/print_jobs_service.dart';
import 'package:device_connect/features/print_jobs/domain/print_job_status.dart';

import '../../fake_http_adapter.dart';

const _jobId = '3f2a9c1e-5b7d-4e8a-9c21-7d4e5f6a8b90';

void main() {
  test('lists pending job ids', () async {
    final adapter = FakeHttpAdapter(
      (_) => jsonBody({
        'jobs': [
          {'id': _jobId},
        ],
      }),
    );

    expect(await PrintJobsService(fakeApiClient(adapter)).pendingJobIds(), [_jobId]);
    expect(adapter.requests.single.uri.toString(), 'https://leaneo.test/api/connect/jobs?status=pending');
  });

  test('fetches a job', () async {
    final adapter = FakeHttpAdapter((_) => jsonBody({'id': _jobId}));

    expect(await PrintJobsService(fakeApiClient(adapter)).jobDetail(_jobId), {'id': _jobId});
    expect(adapter.requests.single.path, '/jobs/$_jobId');
  });

  test('reports a status, sending only the given details', () async {
    final adapter = FakeHttpAdapter((_) => jsonBody(null, 204));
    final service = PrintJobsService(fakeApiClient(adapter));

    await service.reportStatus(_jobId, PrintJobStatus.printed);
    await service.reportStatus(_jobId, PrintJobStatus.failed, errorCode: 'PRINT_FAILED');

    expect(adapter.requests.first.path, '/jobs/$_jobId/status');
    expect(adapter.requests.first.data, {'status': 'printed'});
    expect(adapter.requests.last.data, {'status': 'failed', 'errorCode': 'PRINT_FAILED'});
  });

  test('a 409 on a status report means the job was cancelled', () {
    final service = PrintJobsService(fakeApiClient(FakeHttpAdapter((_) => jsonBody({'error': 'JOB_CANCELLED'}, 409))));
    expect(
      service.reportStatus(_jobId, PrintJobStatus.printing),
      throwsA(isA<AppError>().having((e) => e.code, 'code', ErrorCode.jobCancelled)),
    );
  });

  test('a failed report returns when Leaneo prints the job again, in local time', () async {
    final service = PrintJobsService(
      fakeApiClient(FakeHttpAdapter((_) => jsonBody({'nextAttemptAt': '2026-12-11T09:00:30Z'}))),
    );

    final next = await service.reportStatus(_jobId, PrintJobStatus.failed, errorCode: 'PRINT_FAILED');

    expect(next!.isAtSameMomentAs(DateTime.utc(2026, 12, 11, 9, 0, 30)), isTrue);
    expect(next.isUtc, isFalse);
  });

  test('no retry after the last attempt', () async {
    final service = PrintJobsService(fakeApiClient(FakeHttpAdapter((_) => jsonBody({'nextAttemptAt': null}))));
    expect(await service.reportStatus(_jobId, PrintJobStatus.failed), isNull);
  });

  test('cancels a job', () async {
    final adapter = FakeHttpAdapter((_) => jsonBody(null, 204));

    await PrintJobsService(fakeApiClient(adapter)).cancel(_jobId);

    expect((adapter.requests.single.method, adapter.requests.single.path), ('POST', '/jobs/$_jobId/cancel'));
  });

  test('a 409 on cancel means the retry already started', () {
    final service = PrintJobsService(
      fakeApiClient(FakeHttpAdapter((_) => jsonBody({'error': 'JOB_NOT_CANCELLABLE'}, 409))),
    );
    expect(service.cancel(_jobId), throwsA(isA<AppError>().having((e) => e.code, 'code', ErrorCode.jobNotCancellable)));
  });
}
