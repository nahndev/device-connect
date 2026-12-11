import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/errors/error_messages.dart';
import '../../../../shared/widgets/empty_message.dart';
import '../../domain/printer.dart';
import '../../domain/printer_status.dart';
import '../bloc/printer_log_bloc.dart';
import 'printer_status_label.dart';

/// Recent jobs, results, errors and test pages of one printer (spec A6).
class PrinterLogDialog extends StatelessWidget {
  const PrinterLogDialog({required this.printer, super.key});

  final Printer printer;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => PrinterLogBloc(context.read())..add(PrinterLogOpened(printer.id)),
    child: AlertDialog(
      title: Text('Log: ${printer.displayName}'),
      content: SizedBox(
        width: 480,
        height: 360,
        child: BlocBuilder<PrinterLogBloc, PrinterLogState>(
          builder: (context, state) => state.entries.isEmpty
              ? const EmptyMessage(icon: Icons.history, message: 'Chưa có hoạt động nào.')
              : ListView.separated(
                  itemCount: state.entries.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) => _EntryTile(entry: state.entries[index]),
                ),
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Đóng'))],
    ),
  );
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({required this.entry});

  final PrinterLogEntry entry;

  String get _text {
    final error = switch (entry.errorCode) {
      final code? => ': ${errorMessage(code)}',
      null => '',
    };
    final document = entry.detail ?? '';
    return switch (entry.kind) {
      PrinterLogKind.testPage => entry.errorCode == null ? 'In thử thành công' : 'In thử lỗi$error',
      PrinterLogKind.job => entry.errorCode == null ? 'Đã in $document' : 'Không in được $document$error',
      PrinterLogKind.statusChanged => switch (PrinterStatus.values.asNameMap()[entry.detail]) {
        final status? => 'Trạng thái: ${printerStatusLabel(status)}',
        null => 'Trạng thái thay đổi',
      },
      PrinterLogKind.configChanged => 'Leaneo cập nhật tên hoặc trạng thái bật / tắt',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isError = entry.errorCode != null;
    final time = entry.time;
    String two(int value) => value.toString().padLeft(2, '0');
    return ListTile(
      dense: true,
      leading: Icon(
        isError ? Icons.error_outline : Icons.check_circle_outline,
        color: isError ? theme.colorScheme.error : theme.colorScheme.onSurfaceVariant,
      ),
      title: Text(_text),
      subtitle: Text('${two(time.hour)}:${two(time.minute)}:${two(time.second)} ${two(time.day)}/${two(time.month)}'),
    );
  }
}
