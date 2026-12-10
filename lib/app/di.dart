import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/config/app_config.dart';
import '../core/network/api_client.dart';
import '../features/connection/presentation/bloc/connection_bloc.dart';

/// Provides app-wide repositories and blocs.
class AppDependencies extends StatelessWidget {
  const AppDependencies({required this.config, required this.child, super.key});

  final AppConfig config;
  final Widget child;

  @override
  Widget build(BuildContext context) => MultiRepositoryProvider(
    providers: [
      RepositoryProvider<AppConfig>.value(value: config),
      RepositoryProvider<Dio>(create: (_) => createApiClient(config)),
    ],
    child: MultiBlocProvider(
      providers: [BlocProvider(create: (_) => ConnectionBloc())],
      child: child,
    ),
  );
}
