part of 'printers_bloc.dart';

enum PrintersStatus { initial, loading, loaded, failure }

class PrintersState extends Equatable {
  const PrintersState({this.status = PrintersStatus.initial, this.printers = const [], this.errorCode});

  final PrintersStatus status;
  final List<Printer> printers;
  final String? errorCode;

  PrintersState copyWith({PrintersStatus? status, List<Printer>? printers, String? errorCode}) =>
      PrintersState(status: status ?? this.status, printers: printers ?? this.printers, errorCode: errorCode);

  @override
  List<Object?> get props => [status, printers, errorCode];
}
