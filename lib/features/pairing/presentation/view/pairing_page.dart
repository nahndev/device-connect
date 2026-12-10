import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../bloc/pairing_bloc.dart';

/// First-run pairing screen (A2).
class PairingPage extends StatelessWidget {
  const PairingPage({super.key});

  @override
  Widget build(BuildContext context) =>
      BlocProvider(create: (context) => PairingBloc(context.read<AppConfig>()), child: const _PairingView());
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
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: BlocBuilder<PairingBloc, PairingState>(
          builder: (context, state) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Kết nối với Leaneo', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 24),
              TextField(
                controller: _controller,
                decoration: InputDecoration(
                  labelText: 'Mã ghép nối',
                  errorText: state.status == PairingStatus.invalid ? 'Mã ghép nối không hợp lệ' : null,
                ),
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: state.status == PairingStatus.submitting ? null : _submit,
                child: const Text('Kết nối'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
