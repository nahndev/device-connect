import 'dart:async';

import 'mercure_event.dart';

/// Server-Sent Events parser (WHATWG `text/event-stream`): turns lines into events. Comments (`:`, used by the hub
/// as heartbeats) and `retry` are ignored; the last `id` carries over to later events, as `Last-Event-ID` does.
class SseParser extends StreamTransformerBase<String, MercureEvent> {
  const SseParser();

  static const _defaultType = 'message';

  @override
  Stream<MercureEvent> bind(Stream<String> lines) async* {
    var lastId = '';
    var type = '';
    final data = <String>[];
    await for (final line in lines) {
      if (line.isEmpty) {
        if (data.isNotEmpty) {
          yield MercureEvent(id: lastId, type: type.isEmpty ? _defaultType : type, data: data.join('\n'));
        }
        type = '';
        data.clear();
        continue;
      }
      if (line.startsWith(':')) continue;
      final colon = line.indexOf(':');
      final field = colon < 0 ? line : line.substring(0, colon);
      var value = colon < 0 ? '' : line.substring(colon + 1);
      if (value.startsWith(' ')) value = value.substring(1);
      switch (field) {
        case 'event':
          type = value;
        case 'data':
          data.add(value);
        case 'id' when !value.contains('\u0000'):
          lastId = value;
      }
    }
  }
}
