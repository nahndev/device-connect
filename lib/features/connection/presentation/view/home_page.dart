import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/connection_bloc.dart';

/// Main window once paired (A3): connection status, recent jobs, printers.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final status = context.select((ConnectionBloc bloc) => bloc.state.status);
    return Scaffold(
      appBar: AppBar(title: const Text('Leaneo Connect')),
      body: Center(child: Text('Trạng thái: ${status.name}')),
    );
  }
}
