part of 'printers_bloc.dart';

sealed class PrintersEvent extends Equatable {
  const PrintersEvent();

  @override
  List<Object?> get props => [];
}

/// Loads the printers, then follows the repository.
final class PrintersStarted extends PrintersEvent {
  const PrintersStarted();
}

/// Reads the Windows printers again.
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

final class PrinterTestPageRequested extends PrintersEvent {
  const PrinterTestPageRequested(this.printerId);

  final String printerId;

  @override
  List<Object?> get props => [printerId];
}

final class _PrintersUpdated extends PrintersEvent {
  const _PrintersUpdated(this.printers);

  final List<Printer> printers;

  @override
  List<Object?> get props => [printers];
}

final class _PrintersFailed extends PrintersEvent {
  const _PrintersFailed(this.errorCode);

  final String errorCode;

  @override
  List<Object?> get props => [errorCode];
}
