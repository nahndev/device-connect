import 'package:flutter/material.dart' hide ConnectionState;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/config/app_config.dart';
import '../features/connection/presentation/bloc/connection_bloc.dart';
import '../features/diagnostics/domain/diagnostics_repository.dart';
import '../features/pairing/presentation/view/pairing_page.dart';
import '../features/printers/domain/printers_repository.dart';
import '../features/tray/domain/tray_repository.dart';
import 'app_theme.dart';
import 'di.dart';
import 'home_page.dart';

class App extends StatelessWidget {
  const App({
    required this.config,
    this.trayRepository,
    this.printersRepository,
    this.diagnosticsRepository,
    super.key,
  });

  final AppConfig config;
  final TrayRepository? trayRepository;
  final PrintersRepository? printersRepository;
  final DiagnosticsRepository? diagnosticsRepository;

  @override
  Widget build(BuildContext context) => AppDependencies(
    config: config,
    trayRepository: trayRepository,
    printersRepository: printersRepository,
    diagnosticsRepository: diagnosticsRepository,
    child: MaterialApp(
      title: 'Leaneo Connect',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: BlocBuilder<ConnectionBloc, ConnectionState>(
        buildWhen: (previous, current) => previous.isPaired != current.isPaired,
        builder: (context, state) => state.isPaired ? const HomePage() : const PairingPage(),
      ),
    ),
  );
}
