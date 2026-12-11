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
