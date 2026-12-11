import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../errors/app_error.dart';
import '../errors/error_codes.dart';
import '../logging/logger.dart';
import 'credentials.dart';
import 'credentials_store.dart';
import 'data_protector.dart';

/// Stores [Credentials] as protected JSON in the app support folder.
class FileCredentialsStore implements CredentialsStore {
  FileCredentialsStore(this._protector, {Future<Directory> Function()? directory})
    : _directory = directory ?? getApplicationSupportDirectory;

  final DataProtector _protector;
  final Future<Directory> Function() _directory;

  static const _fileName = 'credentials.dat';
  static const _logger = Logger('credentials');

  Future<File> get _file async => File('${(await _directory()).path}${Platform.pathSeparator}$_fileName');

  @override
  Future<Credentials?> load() async {
    final file = await _file;
    if (!await file.exists()) return null;
    try {
      final json = jsonDecode(await _protector.unprotect(await file.readAsString()));
      return Credentials.fromJson(json as Map<String, Object?>);
    } on Object catch (error) {
      _logger.error('Stored credentials are unreadable', error.runtimeType);
      return null;
    }
  }

  @override
  Future<void> save(Credentials credentials) async {
    final protected = await _protector.protect(jsonEncode(credentials.toJson()));
    final file = await _file;
    try {
      await file.parent.create(recursive: true);
      final temp = File('${file.path}.tmp');
      await temp.writeAsString(protected, flush: true);
      await temp.rename(file.path);
    } on FileSystemException catch (error) {
      throw AppError(ErrorCode.storageFailed, error);
    }
  }

  @override
  Future<void> clear() async {
    final file = await _file;
    if (await file.exists()) await file.delete();
  }
}
