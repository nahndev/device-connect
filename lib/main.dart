import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:window_manager/window_manager.dart';

import 'app/app.dart';
import 'app/app_bloc_observer.dart';
import 'core/config/app_config.dart';
import 'core/platform/url_scheme_registration.dart';
import 'features/pairing/pairing_constants.dart';
import 'features/tray/tray_constants.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  // Created early so the link that launched the app is not missed.
  AppLinks();
  registerUrlSchemeForDevelopment(deepLinkScheme, description: 'Leaneo Connect');
  final config = AppConfig.fromEnvironment();
  assert(
    config.missingKeys.isEmpty,
    'Missing config ${config.missingKeys}; run with --dart-define-from-file=config/local.env',
  );
  // Started by Windows at login: stay in the tray (TrayBloc shows the window if the Connect is not paired yet).
  final startHidden = args.contains(autostartArgument);
  await windowManager.ensureInitialized();
  await windowManager.waitUntilReadyToShow(
    const WindowOptions(title: 'Leaneo Connect', size: Size(1000, 720), minimumSize: Size(480, 560), center: true),
    () async {
      if (startHidden) return;
      await windowManager.show();
      await windowManager.focus();
    },
  );
  Bloc.observer = const AppBlocObserver();
  runApp(App(config: config, startHidden: startHidden));
}
