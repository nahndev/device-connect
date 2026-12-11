part of 'print_jobs_bloc.dart';

sealed class PrintJobsEvent extends Equatable {
  const PrintJobsEvent();

  @override
  List<Object?> get props => [];
}

/// Starts receiving jobs.
final class PrintJobsStarted extends PrintJobsEvent {
  const PrintJobsStarted();
}

/// A job was received or changed status.
final class PrintJobUpdated extends PrintJobsEvent {
  const PrintJobUpdated(this.job);

  final PrintJob job;

  @override
  List<Object?> get props => [job];
}

/// The user cancels the retry Leaneo scheduled for a failed job.
final class PrintJobRetryCancelled extends PrintJobsEvent {
  const PrintJobRetryCancelled(this.job);

  final PrintJob job;

  @override
  List<Object?> get props => [job];
}
