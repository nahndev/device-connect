import 'dart:io';

import 'package:win32_registry/win32_registry.dart';

import '../logging/logger.dart';

/// Registers a URL scheme for the current user (HKCU\Software\Classes) so the browser can open the app. Only for
/// unpackaged runs (`flutter run`, a plain build): the MSIX declares the scheme itself (`protocol_activation`).
void registerUrlSchemeForDevelopment(String scheme, {required String description}) {
  final executable = Platform.resolvedExecutable;
  if (!Platform.isWindows || executable.toLowerCase().contains(r'\windowsapps\')) return;
  try {
    final key = Registry.currentUser.createKey('Software\\Classes\\$scheme')
      ..createValue(RegistryValue.string('', 'URL:$description'))
      ..createValue(const RegistryValue.string('URL Protocol', ''));
    key.createKey(r'shell\open\command').createValue(RegistryValue.string('', '"$executable" "%1"'));
    key.close();
  } on Object catch (error) {
    const Logger('platform').error('URL scheme not registered', error.runtimeType);
  }
}
