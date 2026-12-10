import 'dart:convert';
import 'dart:isolate';

import 'package:windows_core/windows_core.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/errors/error_codes.dart';
import '../domain/printer.dart';
import '../domain/printer_status.dart';
import '../domain/printers_repository.dart';

/// Lists printers through `WindowsPrinters`. Display names and enabled flags stay
/// in memory until the sync with Leaneo exists.
class PrintersRepositoryImpl implements PrintersRepository {
  final _displayNames = <String, String>{};
  final _disabledIds = <String>{};

  @override
  Future<List<Printer>> listPrinters() async {
    try {
      final json = await Isolate.run(WindowsPrinters.listJson);
      return (jsonDecode(json) as List).cast<Map<String, dynamic>>().map(_toPrinter).toList();
    } catch (error) {
      throw AppError(ErrorCode.printersUnavailable, error);
    }
  }

  @override
  Future<void> rename(String printerId, String displayName) async => _displayNames[printerId] = displayName;

  @override
  Future<void> setEnabled(String printerId, {required bool isEnabled}) async =>
      isEnabled ? _disabledIds.remove(printerId) : _disabledIds.add(printerId);

  Printer _toPrinter(Map<String, dynamic> json) {
    final id = json['id'] as String;
    final name = json['name'] as String;
    return Printer(
      id: id,
      windowsName: name,
      displayName: _displayNames[id] ?? name,
      status: PrinterStatus.values.asNameMap()[json['status']] ?? PrinterStatus.error,
      isEnabled: !_disabledIds.contains(id),
    );
  }
}
