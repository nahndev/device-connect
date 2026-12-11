part of 'printers_bloc.dart';

enum PrintersStatus { initial, loading, loaded, failure }

/// Outcome of the last test page; [serial] tells two identical outcomes apart.
class TestPageResult extends Equatable {
  const TestPageResult(this.printerId, {required this.serial, this.errorCode});

  final String printerId;
  final String? errorCode;
  final int serial;

  @override
  List<Object?> get props => [printerId, errorCode, serial];
}

class PrintersState extends Equatable {
  const PrintersState({
    this.status = PrintersStatus.initial,
    this.printers = const [],
    this.errorCode,
    this.testingPrinterIds = const {},
    this.testPageResult,
  });

  final PrintersStatus status;
  final List<Printer> printers;
  final String? errorCode;

  /// Printers printing a test page right now.
  final Set<String> testingPrinterIds;
  final TestPageResult? testPageResult;

  int get testPageSerial => testPageResult?.serial ?? 0;

  PrintersState copyWith({
    PrintersStatus? status,
    List<Printer>? printers,
    String? errorCode,
    Set<String>? testingPrinterIds,
    TestPageResult? testPageResult,
  }) => PrintersState(
    status: status ?? this.status,
    printers: printers ?? this.printers,
    errorCode: errorCode,
    testingPrinterIds: testingPrinterIds ?? this.testingPrinterIds,
    testPageResult: testPageResult ?? this.testPageResult,
  );

  @override
  List<Object?> get props => [status, printers, errorCode, testingPrinterIds, testPageResult];
}
