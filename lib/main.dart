import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:window_manager/window_manager.dart';

import 'app/app.dart';
import 'app/app_bloc_observer.dart';
import 'core/config/app_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = AppConfig.fromEnvironment();
  assert(
    config.missingKeys.isEmpty,
    'Missing config ${config.missingKeys}; run with --dart-define-from-file=config/local.env',
  );
  await windowManager.ensureInitialized();
  await windowManager.waitUntilReadyToShow(
    const WindowOptions(title: 'Leaneo Connect', size: Size(1000, 720), minimumSize: Size(480, 560), center: true),
    () async {
      await windowManager.show();
      await windowManager.focus();
    },
  );
  Bloc.observer = const AppBlocObserver();
  runApp(App(config: config));
}
