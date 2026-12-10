import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/errors/error_messages.dart';
import '../../domain/diagnostics_repository.dart';
import '../bloc/diagnostics_bloc.dart';

/// "Kiểm tra kết nối" (spec A6): shows the result in a snack bar.
class ConnectionCheckButton extends StatelessWidget {
  const ConnectionCheckButton({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => DiagnosticsBloc(context.read<DiagnosticsRepository>()),
    child: BlocConsumer<DiagnosticsBloc, DiagnosticsState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        final message = switch (state.status) {
          DiagnosticsStatus.success => 'Kết nối tới Leaneo bình thường.',
          DiagnosticsStatus.failure => errorMessage(state.errorCode ?? ''),
          DiagnosticsStatus.initial || DiagnosticsStatus.checking => null,
        };
        if (message != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(message)));
        }
      },
      builder: (context, state) {
        final isChecking = state.status == DiagnosticsStatus.checking;
        return OutlinedButton.icon(
          onPressed: isChecking
              ? null
              : () => context.read<DiagnosticsBloc>().add(const DiagnosticsConnectionCheckRequested()),
          icon: isChecking
              ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.network_check),
          label: const Text('Kiểm tra kết nối'),
        );
      },
    ),
  );
}
