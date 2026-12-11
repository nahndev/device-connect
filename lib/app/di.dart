import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/config/app_config.dart';
import '../core/network/api_client.dart';
import '../core/storage/credentials_store.dart';
import '../core/storage/dpapi_data_protector.dart';
import '../core/storage/file_credentials_store.dart';
import '../features/connection/presentation/bloc/connection_bloc.dart';
import '../features/diagnostics/data/diagnostics_repository_impl.dart';
import '../features/diagnostics/domain/diagnostics_repository.dart';
import '../features/print_jobs/presentation/bloc/print_jobs_bloc.dart';
import '../features/printers/data/printers_repository_impl.dart';
import '../features/printers/domain/printers_repository.dart';
import '../features/printers/presentation/bloc/printers_bloc.dart';
import '../features/tray/data/tray_repository_impl.dart';
import '../features/tray/domain/tray_repository.dart';
import '../features/tray/presentation/bloc/tray_bloc.dart';

/// Provides app-wide repositories and blocs. Repositories can be overridden in tests.
class AppDependencies extends StatelessWidget {
  const AppDependencies({
    required this.config,
    required this.child,
    this.trayRepository,
    this.printersRepository,
    this.diagnosticsRepository,
    this.credentialsStore,
    super.key,
  });

  final AppConfig config;
  final TrayRepository? trayRepository;
  final PrintersRepository? printersRepository;
  final DiagnosticsRepository? diagnosticsRepository;
  final CredentialsStore? credentialsStore;
  final Widget child;

  @override
  Widget build(BuildContext context) => MultiRepositoryProvider(
    providers: [
      RepositoryProvider<AppConfig>.value(value: config),
      RepositoryProvider<ApiClient>(create: (_) => ApiClient(config)),
      RepositoryProvider<CredentialsStore>(
        create: (_) => credentialsStore ?? FileCredentialsStore(const DpapiDataProtector()),
      ),
      RepositoryProvider<TrayRepository>(create: (_) => trayRepository ?? TrayRepositoryImpl()),
      RepositoryProvider<PrintersRepository>(create: (_) => printersRepository ?? PrintersRepositoryImpl()),
      RepositoryProvider<DiagnosticsRepository>(
        create: (context) => diagnosticsRepository ?? DiagnosticsRepositoryImpl(context.read<ApiClient>()),
      ),
    ],
    child: MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => ConnectionBloc()),
        BlocProvider(
          lazy: false,
          create: (context) =>
              TrayBloc(context.read<TrayRepository>(), context.read<ConnectionBloc>())..add(const TrayStarted()),
        ),
        BlocProvider(
          create: (context) => PrintersBloc(context.read<PrintersRepository>())..add(const PrintersRequested()),
        ),
        BlocProvider(create: (_) => PrintJobsBloc()),
      ],
      child: child,
    ),
  );
}
