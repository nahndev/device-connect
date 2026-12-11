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
                final isBusy = state.isBusy;
                final isSubmitting = state.status == PairingStatus.submitting;
                final isWaitingForBrowser = state.status == PairingStatus.waitingForBrowser;
                // A browser attempt carries no code: its error goes under the browser button.
                final codeErrorCode = state.code.isEmpty ? null : state.errorCode;
                final browserErrorCode = state.code.isEmpty ? state.errorCode : null;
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
                      enabled: !isBusy,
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
                        errorText: codeErrorCode == null ? null : errorMessage(codeErrorCode),
                        errorMaxLines: 3,
                      ),
                      onSubmitted: (_) => _submit(),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: isBusy ? null : _submit,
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
                    if (isWaitingForBrowser) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                          const SizedBox(width: 12),
                          Flexible(
                            child: Text('Đang chờ xác nhận trong trình duyệt…', style: theme.textTheme.bodyMedium),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => context.read<PairingBloc>().add(const PairingBrowserCancelled()),
                        child: const Text('Huỷ'),
                      ),
                    ] else
                      OutlinedButton.icon(
                        onPressed: isBusy
                            ? null
                            : () => context.read<PairingBloc>().add(const PairingBrowserRequested()),
                        icon: const Icon(Icons.open_in_browser),
                        label: const Text('Kết nối với Leaneo qua trình duyệt'),
                      ),
                    if (browserErrorCode != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        errorMessage(browserErrorCode),
                        style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error),
                        textAlign: TextAlign.center,
                      ),
                    ],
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
