/// Mercure topic and event names agreed with Leaneo (spec §4.2).
abstract final class MercureContract {
  static const newJobEvent = 'job.created';
  static const configChangedEvent = 'printer.config_changed';

  static String jobsTopic(String connectId) => '/connect/$connectId/jobs';
}
