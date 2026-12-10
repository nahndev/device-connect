import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/errors/error_messages.dart';
import '../../../../shared/theme/status_colors.dart';
import '../../../../shared/widgets/empty_message.dart';
import '../../../../shared/widgets/section_card.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../bloc/printers_bloc.dart';

/// Printer list with per-printer actions (spec A4).
class PrintersSection extends StatelessWidget {
  const PrintersSection({super.key});

  @override
  Widget build(BuildContext context) => SectionCard(
    title: 'Máy in',
    trailing: IconButton(
      tooltip: 'Làm mới',
      icon: const Icon(Icons.refresh),
      onPressed: () => context.read<PrintersBloc>().add(const PrintersRequested()),
    ),
    child: BlocBuilder<PrintersBloc, PrintersState>(
      builder: (context, state) => switch (state.status) {
        PrintersStatus.initial || PrintersStatus.loading => const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        ),
        PrintersStatus.failure => EmptyMessage(icon: Icons.error_outline, message: errorMessage(state.errorCode ?? '')),
        PrintersStatus.loaded when state.printers.isEmpty => const EmptyMessage(
          icon: Icons.print_disabled_outlined,
          message: 'Chưa có máy in nào được cài trong Windows.',
        ),
        PrintersStatus.loaded => Column(
          children: [
            for (final (index, printer) in state.printers.indexed) ...[
              if (index > 0) const Divider(height: 1),
              _PrinterTile(printer: printer),
            ],
          ],
        ),
      },
    ),
  );
}

class _PrinterTile extends StatelessWidget {
  const _PrinterTile({required this.printer});

  final Printer printer;

  @override
  Widget build(BuildContext context) {
    final colors = StatusColors.of(context);
    final (color, label) = switch (printer.status) {
      PrinterStatus.ready => (colors.success, 'Sẵn sàng'),
      PrinterStatus.busy => (colors.warning, 'Đang in'),
      PrinterStatus.offline => (colors.neutral, 'Ngoại tuyến'),
      PrinterStatus.error => (colors.danger, 'Lỗi'),
      PrinterStatus.notFound => (colors.neutral, 'Không tìm thấy'),
    };
    final hasWindowsName = printer.windowsName != printer.displayName;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(printer.isEnabled ? Icons.print_outlined : Icons.print_disabled_outlined),
      title: Text(printer.displayName),
      subtitle: Wrap(
        spacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          StatusBadge(color: color, label: label),
          if (hasWindowsName) Text('Windows: ${printer.windowsName}'),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Switch(
            value: printer.isEnabled,
            onChanged: (value) => context.read<PrintersBloc>().add(PrinterEnabledToggled(printer.id, isEnabled: value)),
          ),
          _PrinterMenu(printer: printer),
        ],
      ),
    );
  }
}

enum _PrinterMenuAction { rename, testPage, log }

class _PrinterMenu extends StatelessWidget {
  const _PrinterMenu({required this.printer});

  final Printer printer;

  Future<void> _rename(BuildContext context) async {
    final bloc = context.read<PrintersBloc>();
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _RenameDialog(initialName: printer.displayName),
    );
    if (name != null) bloc.add(PrinterRenamed(printer.id, name));
  }

  @override
  Widget build(BuildContext context) => PopupMenuButton<_PrinterMenuAction>(
    tooltip: 'Thao tác',
    onSelected: (action) => switch (action) {
      _PrinterMenuAction.rename => _rename(context),
      _PrinterMenuAction.testPage || _PrinterMenuAction.log => null,
    },
    itemBuilder: (_) => const [
      PopupMenuItem(
        value: _PrinterMenuAction.rename,
        child: ListTile(leading: Icon(Icons.edit_outlined), title: Text('Đổi tên')),
      ),
      // In thử and Xem log come with the diagnostics feature (A6).
      PopupMenuItem(
        value: _PrinterMenuAction.testPage,
        enabled: false,
        child: ListTile(leading: Icon(Icons.description_outlined), title: Text('In thử')),
      ),
      PopupMenuItem(
        value: _PrinterMenuAction.log,
        enabled: false,
        child: ListTile(leading: Icon(Icons.history), title: Text('Xem log')),
      ),
    ],
  );
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.initialName});

  final String initialName;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _controller = TextEditingController(text: widget.initialName);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() => Navigator.of(context).pop(_controller.text);

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Đổi tên máy in'),
    content: TextField(
      controller: _controller,
      autofocus: true,
      decoration: const InputDecoration(labelText: 'Tên hiển thị', helperText: 'Tên trong Windows không đổi.'),
      onSubmitted: (_) => _submit(),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Huỷ')),
      FilledButton(onPressed: _submit, child: const Text('Lưu')),
    ],
  );
}
