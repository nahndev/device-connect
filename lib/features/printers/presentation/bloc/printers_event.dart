part of 'printers_bloc.dart';

sealed class PrintersEvent extends Equatable {
  const PrintersEvent();

  @override
  List<Object?> get props => [];
}

/// Loads or refreshes the list.
final class PrintersRequested extends PrintersEvent {
  const PrintersRequested();
}

final class PrinterRenamed extends PrintersEvent {
  const PrinterRenamed(this.printerId, this.displayName);

  final String printerId;
  final String displayName;

  @override
  List<Object?> get props => [printerId, displayName];
}

final class PrinterEnabledToggled extends PrintersEvent {
  const PrinterEnabledToggled(this.printerId, {required this.isEnabled});

  final String printerId;
  final bool isEnabled;

  @override
  List<Object?> get props => [printerId, isEnabled];
}
