import 'package:flutter/material.dart' hide ConnectionState;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../shared/errors/error_messages.dart';
import '../../../../shared/theme/status_colors.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../bloc/connection_bloc.dart';

/// Connection status and Connect info (spec A3). [actions] sit under the info.
class ConnectionPanel extends StatelessWidget {
  const ConnectionPanel({this.actions = const [], super.key});

  final List<Widget> actions;

  Future<void> _confirmUnpair(BuildContext context) async {
    final bloc = context.read<ConnectionBloc>();
    final isConfirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Huỷ ghép nối?'),
        content: const Text('Máy tính này sẽ không nhận lệnh in từ Leaneo cho tới khi được ghép nối lại.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Không')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Huỷ ghép nối')),
        ],
      ),
    );
    if (isConfirmed ?? false) bloc.add(const ConnectionUnpaired());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = StatusColors.of(context);
    final version = context.read<AppConfig>().appVersion;
    return BlocBuilder<ConnectionBloc, ConnectionState>(
      builder: (context, state) {
        final (color, label, description) = switch (state.status) {
          ConnectionStatus.connected => (colors.success, 'Đã kết nối', 'Sẵn sàng nhận lệnh in từ Leaneo.'),
          ConnectionStatus.reconnecting => (colors.warning, 'Đang kết nối lại', 'Mất kết nối, đang tự kết nối lại.'),
          ConnectionStatus.failed => (colors.danger, 'Không kết nối được', 'Cần kiểm tra kết nối hoặc ghép nối lại.'),
          ConnectionStatus.unpaired => (colors.neutral, 'Chưa ghép nối', ''),
        };
        return Card.outlined(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StatusBadge(color: color, label: label),
                const SizedBox(height: 4),
                Text(switch (state.errorCode) {
                  final errorCode? => errorMessage(errorCode),
                  null => description,
                }, style: theme.textTheme.bodyMedium),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 32,
                  runSpacing: 8,
                  children: [
                    _InfoItem(label: 'Tên', value: state.connectName),
                    _InfoItem(label: 'Khách hàng', value: state.customerName),
                    _InfoItem(label: 'Site', value: state.siteName),
                    _InfoItem(label: 'Phiên bản', value: version),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ...actions,
                    TextButton.icon(
                      onPressed: () => _confirmUnpair(context),
                      icon: const Icon(Icons.link_off),
                      label: const Text('Huỷ ghép nối'),
                      style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _InfoItem extends StatelessWidget {
  const _InfoItem({required this.label, required this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: textTheme.labelMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
        Text(value == null || value!.isEmpty ? '—' : value!, style: textTheme.bodyLarge),
      ],
    );
  }
}
