part of 'print_jobs_bloc.dart';

class PrintJobsState extends Equatable {
  const PrintJobsState({this.jobs = const []});

  final List<PrintJob> jobs;

  @override
  List<Object?> get props => [jobs];
}
