import '../../../core/errors/app_error.dart';
import '../../../core/errors/error_codes.dart';
import '../../../core/network/api_client.dart';
import '../domain/diagnostics_repository.dart';

class DiagnosticsRepositoryImpl implements DiagnosticsRepository {
  const DiagnosticsRepositoryImpl(this._api);

  final ApiClient _api;

  static const _proxyAuthenticationRequired = 407;

  @override
  Future<void> checkConnection() async {
    if (await _api.head('') == _proxyAuthenticationRequired) throw const AppError(ErrorCode.proxyBlocked);
  }
}
