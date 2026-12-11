import 'package:flutter/material.dart' hide ConnectionState;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/config/app_config.dart';
import '../core/storage/credentials_store.dart';
import '../features/connection/domain/connection_repository.dart';
import '../features/connection/presentation/bloc/connection_bloc.dart';
import '../features/diagnostics/domain/diagnostics_repository.dart';
import '../features/pairing/domain/pairing_repository.dart';
import '../features/print_jobs/domain/print_jobs_repository.dart';
import '../features/pairing/presentation/view/pairing_page.dart';
import '../features/printers/domain/printers_repository.dart';
import '../features/startup/domain/startup_repository.dart';
import '../features/tray/domain/tray_repository.dart';
import 'app_theme.dart';
import 'di.dart';
import 'home_page.dart';

class App extends StatelessWidget {
  const App({
    required this.config,
    this.startHidden = false,
    this.trayRepository,
    this.printersRepository,
    this.diagnosticsRepository,
    this.credentialsStore,
    this.pairingRepository,
    this.connectionRepository,
    this.printJobsRepository,
    this.startupRepository,
    super.key,
  });

  final AppConfig config;
  final bool startHidden;
  final TrayRepository? trayRepository;
  final PrintersRepository? printersRepository;
  final DiagnosticsRepository? diagnosticsRepository;
  final CredentialsStore? credentialsStore;
  final PairingRepository? pairingRepository;
  final ConnectionRepository? connectionRepository;
  final PrintJobsRepository? printJobsRepository;
  final StartupRepository? startupRepository;

  @override
  Widget build(BuildContext context) => AppDependencies(
    config: config,
    startHidden: startHidden,
    trayRepository: trayRepository,
    printersRepository: printersRepository,
    diagnosticsRepository: diagnosticsRepository,
    credentialsStore: credentialsStore,
    pairingRepository: pairingRepository,
    connectionRepository: connectionRepository,
    printJobsRepository: printJobsRepository,
    startupRepository: startupRepository,
    child: MaterialApp(
      title: 'Leaneo Connect',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: BlocBuilder<ConnectionBloc, ConnectionState>(
        buildWhen: (previous, current) =>
            previous.isLoaded != current.isLoaded || previous.isPaired != current.isPaired,
        builder: (context, state) => switch (state) {
          ConnectionState(isLoaded: false) => const Scaffold(body: Center(child: CircularProgressIndicator())),
          ConnectionState(isPaired: true) => const HomePage(),
          _ => const PairingPage(),
        },
      ),
    ),
  );
}
