import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/errors/error_messages.dart';
import '../../domain/startup_repository.dart';
import '../../domain/startup_status.dart';
import '../bloc/startup_bloc.dart';

/// "Khởi động cùng Windows" switch (spec A7).
class StartupSection extends StatelessWidget {
  const StartupSection({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => StartupBloc(context.read<StartupRepository>())..add(const StartupLoadRequested()),
    child: const _StartupTile(),
  );
}

class _StartupTile extends StatefulWidget {
  const _StartupTile();

  @override
  State<_StartupTile> createState() => _StartupTileState();
}

class _StartupTileState extends State<_StartupTile> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => context.read<StartupBloc>().add(const StartupLoadRequested()));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<StartupBloc, StartupState>(
    builder: (context, state) {
      final status = state.status;
      final description = switch (status) {
        StartupStatus.enabled => 'Tự mở, ẩn trong khay, khi đăng nhập Windows.',
        StartupStatus.disabled => 'Tắt: phải tự mở Leaneo Connect sau khi đăng nhập Windows.',
        StartupStatus.disabledByUser => 'Đã tắt trong Cài đặt Windows > Ứng dụng > Khởi động; chỉ bật lại được ở đó.',
        StartupStatus.disabledByPolicy => 'Quản trị viên Windows đã tắt chức năng này.',
        StartupStatus.enabledByPolicy => 'Quản trị viên Windows đã bật chức năng này.',
        StartupStatus.unavailable => 'Chỉ có ở bản cài từ Microsoft Store.',
        null => 'Đang đọc cài đặt…',
      };
      return Card.outlined(
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            SwitchListTile(
              title: const Text('Khởi động cùng Windows'),
              subtitle: Text(switch (state.errorCode) {
                final errorCode? => errorMessage(errorCode),
                null => description,
              }),
              value: status?.isEnabled ?? false,
              onChanged: status != null && status.canChange && !state.isSaving
                  ? (isEnabled) => context.read<StartupBloc>().add(StartupToggled(isEnabled: isEnabled))
                  : null,
            ),
            if (status == StartupStatus.disabledByUser)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                  child: TextButton.icon(
                    onPressed: () => context.read<StartupBloc>().add(const StartupSettingsRequested()),
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('Mở cài đặt khởi động của Windows'),
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}
