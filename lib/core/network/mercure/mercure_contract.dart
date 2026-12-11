/// Mercure topic and event names agreed with the server (spec §4.2).
abstract final class MercureContract {
  static const newJobEvent = 'job.created';
  static const configChangedEvent = 'printer.config_changed';

  /// One topic per Connect, carrying job and printer events.
  static String topic(String connectId) => '/connect/$connectId';
}
