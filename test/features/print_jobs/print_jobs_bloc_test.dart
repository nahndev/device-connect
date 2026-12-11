import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:device_connect/features/print_jobs/presentation/bloc/print_jobs_bloc.dart';
import 'package:device_connect/features/print_jobs/print_jobs_constants.dart';

import '../../fakes.dart';

PrintJob _job(int i, {PrintJobStatus status = PrintJobStatus.printing}) => PrintJob(
  id: 'job-$i',
  documentName: 'Doc $i.pdf',
  printerName: 'HP',
  status: status,
  receivedAt: DateTime(2026, 12, 10, 8, i),
);

void main() {
  blocTest<PrintJobsBloc, PrintJobsState>(
    'updates a job in place, newest first',
    build: () => PrintJobsBloc(FakePrintJobsRepository()),
    act: (bloc) => bloc
      ..add(PrintJobUpdated(_job(1)))
      ..add(PrintJobUpdated(_job(2)))
      ..add(PrintJobUpdated(_job(1, status: PrintJobStatus.printed))),
    skip: 2,
    expect: () => [
      PrintJobsState(
        jobs: [
          _job(2),
          _job(1, status: PrintJobStatus.printed),
        ],
      ),
    ],
  );

  blocTest<PrintJobsBloc, PrintJobsState>(
    'keeps only the most recent jobs',
    build: () => PrintJobsBloc(FakePrintJobsRepository()),
    act: (bloc) {
      for (var i = 0; i < maxRecentJobs + 5; i++) {
        bloc.add(PrintJobUpdated(_job(i)));
      }
    },
    verify: (bloc) {
      expect(bloc.state.jobs, hasLength(maxRecentJobs));
      expect(bloc.state.jobs.first.id, 'job-${maxRecentJobs + 4}');
    },
  );

  final repository = FakePrintJobsRepository();
  blocTest<PrintJobsBloc, PrintJobsState>(
    'starts the repository and shows its updates',
    build: () => PrintJobsBloc(repository),
    act: (bloc) async {
      bloc.add(const PrintJobsStarted());
      await Future<void>.delayed(Duration.zero);
      repository.updatesController.add(_job(1, status: PrintJobStatus.cancelled));
    },
    expect: () => [
      PrintJobsState(jobs: [_job(1, status: PrintJobStatus.cancelled)]),
    ],
    verify: (_) => expect(repository.isStarted, isTrue),
  );
}
