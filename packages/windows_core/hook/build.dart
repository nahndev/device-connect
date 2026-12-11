import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';

const _project = 'native/WindowsCore/WindowsCore.csproj';

// Builds the .NET Native AOT library and bundles it as a code asset.
// Only runs when targeting Windows; other targets (e.g. `flutter test` on macOS) skip it.
void main(List<String> args) async {
  await build(args, (input, output) async {
    if (!input.config.buildCodeAssets) return;
    final code = input.config.code;
    if (code.targetOS != OS.windows) return;

    final rid = code.targetArchitecture == Architecture.arm64 ? 'win-arm64' : 'win-x64';
    final outDir = input.outputDirectory.resolve('dotnet/');
    final result = await Process.run('dotnet', [
      'publish',
      input.packageRoot.resolve(_project).toFilePath(),
      '-c',
      'Release',
      '-r',
      rid,
      '-o',
      outDir.toFilePath(),
    ], environment: _dotnetEnvironment());
    if (result.exitCode != 0) {
      throw Exception('dotnet publish failed:\n${result.stdout}\n${result.stderr}');
    }

    output.assets.code.add(
      CodeAsset(
        package: input.packageName,
        name: 'src/bindings_generated.dart',
        linkMode: DynamicLoadingBundled(),
        file: outDir.resolve('windows_core.dll'),
      ),
    );
    output.dependencies.add(input.packageRoot.resolve('native/WindowsCore/'));
  });
}

// The hooks runner strips the environment to a small allowlist. Restore the variables
// MSBuild (OS), NuGet (APPDATA, ProgramFiles) and the Native AOT linker lookup (vswhere on PATH,
// PROCESSOR_ARCHITECTURE) need, derived from the ones that are kept.
Map<String, String> _dotnetEnvironment() {
  final env = Platform.environment;
  final userProfile = env['USERPROFILE'] ?? '';
  final systemDrive = env['SYSTEMDRIVE'] ?? 'C:';
  final programFilesX86 = env['ProgramFiles(x86)'] ?? '$systemDrive\\Program Files (x86)';
  return {
    'OS': 'Windows_NT',
    'APPDATA': env['APPDATA'] ?? '$userProfile\\AppData\\Roaming',
    'LOCALAPPDATA': env['LOCALAPPDATA'] ?? '$userProfile\\AppData\\Local',
    'ProgramFiles': env['ProgramFiles'] ?? '$systemDrive\\Program Files',
    'ProgramFiles(x86)': programFilesX86,
    'PROCESSOR_ARCHITECTURE': env['PROCESSOR_ARCHITECTURE'] ?? (Abi.current() == Abi.windowsArm64 ? 'ARM64' : 'AMD64'),
    'PATH': '$programFilesX86\\Microsoft Visual Studio\\Installer;${env['PATH'] ?? ''}',
  };
}
