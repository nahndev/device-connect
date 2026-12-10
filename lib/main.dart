import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'app/app.dart';
import 'app/app_bloc_observer.dart';
import 'core/config/app_config.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final config = AppConfig.fromEnvironment();
  assert(
    config.missingKeys.isEmpty,
    'Missing config ${config.missingKeys}; run with --dart-define-from-file=config/local.env',
  );
  Bloc.observer = const AppBlocObserver();
  runApp(App(config: config));
}
