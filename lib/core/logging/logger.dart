import 'dart:developer' as developer;

/// App logger. Never log document content or tokens (spec §4.1).
class Logger {
  const Logger(this.name);

  final String name;

  void info(String message) => developer.log(message, name: name);

  void error(String message, [Object? error, StackTrace? stackTrace]) =>
      developer.log(message, name: name, level: 1000, error: error, stackTrace: stackTrace);
}
