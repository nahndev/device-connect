part of 'print_jobs_bloc.dart';

sealed class PrintJobsEvent extends Equatable {
  const PrintJobsEvent();

  @override
  List<Object?> get props => [];
}

/// A job was received or changed status.
final class PrintJobUpdated extends PrintJobsEvent {
  const PrintJobUpdated(this.job);

  final PrintJob job;

  @override
  List<Object?> get props => [job];
}
