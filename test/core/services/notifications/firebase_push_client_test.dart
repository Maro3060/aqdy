import 'package:aqdy/core/services/notifications/firebase_push_client.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('round-trips notification payloads with Arabic text', () {
    const data = {
      'type': 'analysis_done',
      'chat_id': 'chat-1',
      'notification_id': 'notification-1',
      'title': 'عقد إيجار',
    };

    final decoded = decodePushPayload(encodePushPayload(data));

    expect(decoded, data);
  });

  test('returns an empty map for missing or malformed payloads', () {
    for (final payload in [
      null,
      '',
      'not-json',
      '[]',
      '"text"',
      '{"nested":{"value":1}}',
    ]) {
      expect(decodePushPayload(payload), isEmpty, reason: '$payload');
    }
  });

  test('converts scalar payload values to strings', () {
    expect(decodePushPayload('{"chat_id":"chat-1","count":2,"read":false}'), {
      'chat_id': 'chat-1',
      'count': '2',
      'read': 'false',
    });
  });
}
