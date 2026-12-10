import 'package:equatable/equatable.dart';

import 'printer_status.dart';

class Printer extends Equatable {
  const Printer({
    required this.id,
    required this.windowsName,
    required this.displayName,
    required this.status,
    this.isEnabled = true,
  });

  /// Bound to the device info, never to the name.
  final String id;
  final String windowsName;
  final String displayName;
  final PrinterStatus status;
  final bool isEnabled;

  Printer copyWith({String? displayName, PrinterStatus? status, bool? isEnabled}) => Printer(
    id: id,
    windowsName: windowsName,
    displayName: displayName ?? this.displayName,
    status: status ?? this.status,
    isEnabled: isEnabled ?? this.isEnabled,
  );

  @override
  List<Object?> get props => [id, windowsName, displayName, status, isEnabled];
}
