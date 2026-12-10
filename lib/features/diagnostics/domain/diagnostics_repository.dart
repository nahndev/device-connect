abstract interface class DiagnosticsRepository {
  /// Throws an `AppError` with the cause when Leaneo cannot be reached (spec A6).
  Future<void> checkConnection();
}
