import 'dart:io';

import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';

const _project = 'native/LeaneoWindows/LeaneoWindows.csproj';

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
    ]);
    if (result.exitCode != 0) {
      throw Exception('dotnet publish failed:\n${result.stdout}\n${result.stderr}');
    }

    output.assets.code.add(
      CodeAsset(
        package: input.packageName,
        name: 'leaneo_windows_bindings_generated.dart',
        linkMode: DynamicLoadingBundled(),
        file: outDir.resolve('leaneo_windows.dll'),
      ),
    );
    output.dependencies.add(input.packageRoot.resolve('native/LeaneoWindows/'));
  });
}
