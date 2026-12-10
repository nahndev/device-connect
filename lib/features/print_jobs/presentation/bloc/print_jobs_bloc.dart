import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/print_job.dart';
import '../../print_jobs_constants.dart';

export '../../domain/print_job.dart';
export '../../domain/print_job_status.dart';

part 'print_jobs_event.dart';
part 'print_jobs_state.dart';

/// Recent jobs for the main window, newest first.
class PrintJobsBloc extends Bloc<PrintJobsEvent, PrintJobsState> {
  PrintJobsBloc() : super(const PrintJobsState()) {
    on<PrintJobUpdated>(_onUpdated);
  }

  void _onUpdated(PrintJobUpdated event, Emitter<PrintJobsState> emit) {
    final jobs = [event.job, ...state.jobs.where((job) => job.id != event.job.id)]
      ..sort((a, b) => b.receivedAt.compareTo(a.receivedAt));
    emit(PrintJobsState(jobs: jobs.take(maxRecentJobs).toList()));
  }
}
