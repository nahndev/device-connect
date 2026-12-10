import 'package:flutter/material.dart' hide ConnectionState;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/config/app_config.dart';
import '../features/connection/presentation/bloc/connection_bloc.dart';
import '../features/connection/presentation/view/home_page.dart';
import '../features/pairing/presentation/view/pairing_page.dart';
import 'di.dart';

class App extends StatelessWidget {
  const App({required this.config, super.key});

  final AppConfig config;

  @override
  Widget build(BuildContext context) => AppDependencies(
    config: config,
    child: MaterialApp(
      title: 'Leaneo Connect',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF1F6FEB)),
      home: BlocBuilder<ConnectionBloc, ConnectionState>(
        buildWhen: (previous, current) => previous.isPaired != current.isPaired,
        builder: (context, state) => state.isPaired ? const HomePage() : const PairingPage(),
      ),
    ),
  );
}
