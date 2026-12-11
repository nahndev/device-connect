import 'package:flutter_test/flutter_test.dart';
import 'package:device_connect/core/network/mercure/mercure_event.dart';
import 'package:device_connect/core/network/mercure/sse_parser.dart';

Future<List<MercureEvent>> _parse(List<String> lines) =>
    Stream.fromIterable(lines).transform(const SseParser()).toList();

void main() {
  test('parses id, event type and data, dispatched on a blank line', () async {
    expect(await _parse(['id: e1', 'event: job.created', 'data: {"jobId":"j1"}', '']), [
      const MercureEvent(id: 'e1', type: 'job.created', data: '{"jobId":"j1"}'),
    ]);
  });

  test('joins multi-line data and defaults the type to message', () async {
    expect(await _parse(['data: a', 'data:b', '']), [const MercureEvent(id: '', type: 'message', data: 'a\nb')]);
  });

  test('ignores heartbeat comments, retry and unknown fields', () async {
    expect(await _parse([':', '', 'retry: 1000', 'foo: bar', '']), isEmpty);
  });

  test('keeps the last id for later events and drops an event cut before its blank line', () async {
    expect(await _parse(['id: e1', 'data: 1', '', 'data: 2', '', 'data: cut']), [
      const MercureEvent(id: 'e1', type: 'message', data: '1'),
      const MercureEvent(id: 'e1', type: 'message', data: '2'),
    ]);
  });

  test('the event type does not carry over', () async {
    expect(await _parse(['event: job.created', 'data: 1', '', 'data: 2', '']), [
      const MercureEvent(id: '', type: 'job.created', data: '1'),
      const MercureEvent(id: '', type: 'message', data: '2'),
    ]);
  });
}
