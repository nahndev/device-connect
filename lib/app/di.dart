import 'package:app_links/app_links.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/auth/device_key.dart';
import '../core/auth/token_provider.dart';
import '../core/auth/windows_device_key.dart';
import '../core/config/app_config.dart';
import '../core/network/api_client.dart';
import '../core/network/mercure/mercure_client.dart';
import '../core/printing/pdf_printer.dart';
import '../core/network/services/device_service.dart';
import '../core/storage/credentials_store.dart';
import '../core/storage/dpapi_data_protector.dart';
import '../core/storage/file_credentials_store.dart';
import '../features/connection/data/connection_repository_impl.dart';
import '../features/connection/domain/connection_repository.dart';
import '../features/connection/presentation/bloc/connection_bloc.dart';
import '../features/diagnostics/data/diagnostics_repository_impl.dart';
import '../features/diagnostics/domain/diagnostics_repository.dart';
import '../features/pairing/data/oauth_flow.dart';
import '../features/pairing/data/pairing_repository_impl.dart';
import '../features/pairing/domain/pairing_repository.dart';
import '../features/print_jobs/data/pdf_downloader.dart';
import '../features/print_jobs/data/print_jobs_repository_impl.dart';
import '../features/print_jobs/data/print_jobs_service.dart';
import '../features/print_jobs/domain/print_jobs_repository.dart';
import '../features/print_jobs/presentation/bloc/print_jobs_bloc.dart';
import '../features/printers/data/memory_printer_log.dart';
import '../features/printers/data/printer_platform.dart';
import '../features/printers/data/printers_repository_impl.dart';
import '../features/printers/data/printers_service.dart';
import '../features/printers/domain/printer_log.dart';
import '../features/printers/domain/printers_repository.dart';
import '../features/printers/presentation/bloc/printers_bloc.dart';
import '../features/startup/data/startup_repository_impl.dart';
import '../features/startup/domain/startup_repository.dart';
import '../features/tray/data/tray_repository_impl.dart';
import '../features/tray/domain/tray_repository.dart';
import '../features/tray/presentation/bloc/tray_bloc.dart';

/// Provides app-wide repositories and blocs. Repositories can be overridden in tests.
class AppDependencies extends StatelessWidget {
  const AppDependencies({
    required this.config,
    required this.child,
    this.startHidden = false,
    this.trayRepository,
    this.printersRepository,
    this.diagnosticsRepository,
    this.credentialsStore,
    this.deviceKey,
    this.pairingRepository,
    this.connectionRepository,
    this.printJobsRepository,
    this.startupRepository,
    super.key,
  });

  final AppConfig config;

  /// Started at Windows login: the window stays hidden in the tray.
  final bool startHidden;
  final TrayRepository? trayRepository;
  final PrintersRepository? printersRepository;
  final DiagnosticsRepository? diagnosticsRepository;
  final CredentialsStore? credentialsStore;
  final DeviceKey? deviceKey;
  final PairingRepository? pairingRepository;
  final ConnectionRepository? connectionRepository;
  final PrintJobsRepository? printJobsRepository;
  final StartupRepository? startupRepository;
  final Widget child;

  @override
  Widget build(BuildContext context) => MultiRepositoryProvider(
    providers: [
      RepositoryProvider<AppConfig>.value(value: config),
      RepositoryProvider<ApiClient>(create: (_) => ApiClient(config)),
      RepositoryProvider<CredentialsStore>(
        create: (_) => credentialsStore ?? FileCredentialsStore(const DpapiDataProtector()),
      ),
      RepositoryProvider<DeviceService>(create: (context) => DeviceService(context.read<ApiClient>())),
      RepositoryProvider<DeviceKey>(create: (_) => deviceKey ?? const WindowsDeviceKey()),
      RepositoryProvider<TokenProvider>(
        lazy: false,
        create: (context) {
          final api = context.read<ApiClient>();
          final tokens = TokenProvider(
            context.read<DeviceService>(),
            context.read<DeviceKey>(),
            context.read<CredentialsStore>(),
            config,
          );
          api.authenticate(tokens);
          return tokens;
        },
        dispose: (tokens) => tokens.dispose(),
      ),
      RepositoryProvider<PairingRepository>(
        create: (context) =>
            pairingRepository ??
            PairingRepositoryImpl(
              context.read<DeviceService>(),
              context.read<DeviceKey>(),
              context.read<CredentialsStore>(),
              OAuthFlow(
                config,
                links: AppLinks().uriLinkStream,
                launch: (url) => launchUrl(url, mode: LaunchMode.externalApplication),
              ),
              appVersion: config.appVersion,
            ),
      ),
      RepositoryProvider<ConnectionRepository>(
        create: (context) =>
            connectionRepository ??
            ConnectionRepositoryImpl(
              MercureClient(config),
              context.read<TokenProvider>(),
              context.read<CredentialsStore>(),
              context.read<DeviceService>(),
              context.read<DeviceKey>(),
            ),
        dispose: (repository) => repository.dispose(),
      ),
      RepositoryProvider<StartupRepository>(create: (_) => startupRepository ?? const StartupRepositoryImpl()),
      RepositoryProvider<TrayRepository>(create: (_) => trayRepository ?? TrayRepositoryImpl()),
      RepositoryProvider<PrinterLog>(create: (_) => MemoryPrinterLog()),
      RepositoryProvider<PdfPrinter>(create: (_) => const WindowsPdfPrinter()),
      RepositoryProvider<PrintersRepository>(
        create: (context) =>
            printersRepository ??
            PrintersRepositoryImpl(
              PrintersService(context.read<ApiClient>()),
              const WindowsPrinterPlatform(),
              context.read<PdfPrinter>(),
              context.read<PrinterLog>(),
              context.read<ConnectionRepository>(),
            ),
        dispose: (repository) => repository.dispose(),
      ),
      RepositoryProvider<PrintJobsRepository>(
        create: (context) =>
            printJobsRepository ??
            PrintJobsRepositoryImpl(
              PrintJobsService(context.read<ApiClient>()),
              PdfDownloader(),
              context.read<PdfPrinter>(),
              context.read<PrintersRepository>(),
              context.read<PrinterLog>(),
              context.read<ConnectionRepository>(),
            ),
        dispose: (repository) => repository.dispose(),
      ),
      RepositoryProvider<DiagnosticsRepository>(
        create: (context) => diagnosticsRepository ?? DiagnosticsRepositoryImpl(context.read<ApiClient>()),
      ),
    ],
    child: MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => ConnectionBloc(context.read<ConnectionRepository>())..add(const ConnectionStarted()),
        ),
        BlocProvider(
          lazy: false,
          create: (context) =>
              TrayBloc(context.read<TrayRepository>(), context.read<ConnectionBloc>(), startHidden: startHidden)
                ..add(const TrayStarted()),
        ),
        BlocProvider(
          create: (context) => PrintersBloc(context.read<PrintersRepository>())..add(const PrintersStarted()),
        ),
        BlocProvider(
          create: (context) => PrintJobsBloc(context.read<PrintJobsRepository>())..add(const PrintJobsStarted()),
        ),
      ],
      child: child,
    ),
  );
}
