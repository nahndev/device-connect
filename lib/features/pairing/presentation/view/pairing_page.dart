import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/errors/error_messages.dart';
import '../../../connection/presentation/bloc/connection_bloc.dart';
import '../../pairing_constants.dart';
import '../bloc/pairing_bloc.dart';
import 'pairing_code_formatter.dart';

/// First-run pairing screen (spec A2).
class PairingPage extends StatelessWidget {
  const PairingPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => PairingBloc(context.read()),
    child: BlocListener<PairingBloc, PairingState>(
      listenWhen: (previous, current) => current.status == PairingStatus.success,
      listener: (context, state) => context.read<ConnectionBloc>().add(ConnectionPaired(state.credentials!)),
      child: const _PairingView(),
    ),
  );
}

class _PairingView extends StatefulWidget {
  const _PairingView();

  @override
  State<_PairingView> createState() => _PairingViewState();
}

class _PairingViewState extends State<_PairingView> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() => context.read<PairingBloc>().add(PairingCodeSubmitted(_controller.text));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final connectionErrorCode = context.select((ConnectionBloc bloc) => bloc.state.errorCode);
    final hint = List.filled(pairingCodeLength ~/ pairingCodeGroupSize, 'X' * pairingCodeGroupSize).join('-');
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: BlocBuilder<PairingBloc, PairingState>(
              builder: (context, state) {
                final isSubmitting = state.status == PairingStatus.submitting || state.status == PairingStatus.success;
                final errorCode = state.errorCode;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Image.asset('assets/images/logo.png', height: 48),
                    const SizedBox(height: 32),
                    Text('Kết nối với Leaneo', style: theme.textTheme.headlineSmall, textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    Text(
                      'Nhập mã ghép nối được tạo trong Leaneo để máy tính này nhận lệnh in.',
                      style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      textAlign: TextAlign.center,
                    ),
                    if (connectionErrorCode != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        errorMessage(connectionErrorCode),
                        style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    const SizedBox(height: 24),
                    TextField(
                      controller: _controller,
                      enabled: !isSubmitting,
                      autofocus: true,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge,
                      inputFormatters: [
                        PairingCodeFormatter(length: pairingCodeLength, groupSize: pairingCodeGroupSize),
                      ],
                      decoration: InputDecoration(
                        labelText: 'Mã ghép nối',
                        hintText: hint,
                        border: const OutlineInputBorder(),
                        errorText: errorCode == null ? null : errorMessage(errorCode),
                        errorMaxLines: 3,
                      ),
                      onSubmitted: (_) => _submit(),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: isSubmitting ? null : _submit,
                      child: isSubmitting
                          ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text('Kết nối'),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        const Expanded(child: Divider()),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text('hoặc', style: theme.textTheme.labelMedium),
                        ),
                        const Expanded(child: Divider()),
                      ],
                    ),
                    const SizedBox(height: 24),
                    // Enabled once the OAuth + PKCE flow and deep link exist (spec §4.1).
                    OutlinedButton.icon(
                      onPressed: null,
                      icon: const Icon(Icons.open_in_browser),
                      label: const Text('Kết nối với Leaneo qua trình duyệt'),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
