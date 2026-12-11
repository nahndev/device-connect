import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/app_error.dart';
import '../../domain/print_job.dart';
import '../../domain/print_jobs_repository.dart';
import '../../print_jobs_constants.dart';

export '../../domain/print_job.dart';
export '../../domain/print_job_status.dart';

part 'print_jobs_event.dart';
part 'print_jobs_state.dart';

/// Recent jobs for the main window, newest first.
class PrintJobsBloc extends Bloc<PrintJobsEvent, PrintJobsState> {
  PrintJobsBloc(this._repository) : super(const PrintJobsState()) {
    on<PrintJobsStarted>(_onStarted);
    on<PrintJobUpdated>(_onUpdated);
    on<PrintJobRetryCancelled>(_onRetryCancelled);
  }

  final PrintJobsRepository _repository;
  StreamSubscription<PrintJob>? _subscription;

  void _onStarted(PrintJobsStarted event, Emitter<PrintJobsState> emit) {
    _subscription ??= _repository.updates.listen((job) => add(PrintJobUpdated(job)));
    _repository.start();
  }

  void _onUpdated(PrintJobUpdated event, Emitter<PrintJobsState> emit) {
    final jobs = [event.job, ...state.jobs.where((job) => job.id != event.job.id)]
      ..sort((a, b) => b.receivedAt.compareTo(a.receivedAt));
    emit(state.copyWith(jobs: jobs.take(maxRecentJobs).toList()));
  }

  Future<void> _onRetryCancelled(PrintJobRetryCancelled event, Emitter<PrintJobsState> emit) async {
    final jobId = event.job.id;
    if (state.cancellingJobIds.contains(jobId)) return;
    emit(state.copyWith(cancellingJobIds: {...state.cancellingJobIds, jobId}));
    String? errorCode;
    try {
      await _repository.cancelRetry(event.job);
    } on AppError catch (error) {
      errorCode = error.code;
    }
    emit(
      state.copyWith(
        cancellingJobIds: {...state.cancellingJobIds}..remove(jobId),
        cancelRetryResult: CancelRetryResult(jobId, errorCode: errorCode, serial: state.cancelRetrySerial + 1),
      ),
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
