import '../../../core/network/api_client.dart';

/// Printer sync API (spec A4, B3).
class PrintersService {
  const PrintersService(this._api);

  final ApiClient _api;

  /// Sends `{id, windowsName, status, displayName?, enabled?}` per printer; `displayName` and `enabled` only when
  /// changed on this machine. Returns the server's `{id, displayName, enabled}` per printer (last change wins).
  Future<List<Map<String, Object?>>> sync({required bool isFull, required List<Map<String, Object?>> printers}) async =>
      switch (await _api.post<Map<String, Object?>>('/printers/sync', data: {'full': isFull, 'printers': printers})) {
        {'printers': final List<Object?> items} => items.whereType<Map<String, Object?>>().toList(),
        _ => const [],
      };
}
