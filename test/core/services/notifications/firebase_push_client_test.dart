import 'package:aqdy/core/services/notifications/firebase_push_client.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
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

  test('reads the tap of a local notification that launched the app', () {
    NotificationAppLaunchDetails details(bool launched, String? payload) =>
        NotificationAppLaunchDetails(
          launched,
          notificationResponse: NotificationResponse(
            notificationResponseType:
                NotificationResponseType.selectedNotification,
            payload: payload,
          ),
        );

    expect(launchTapData(details(true, '{"chat_id":"chat-1"}')), {
      'chat_id': 'chat-1',
    });
    expect(launchTapData(details(false, '{"chat_id":"chat-1"}')), isNull);
    expect(launchTapData(details(true, null)), isNull);
    expect(launchTapData(null), isNull);
  });

  test('converts scalar payload values to strings', () {
    expect(decodePushPayload('{"chat_id":"chat-1","count":2,"read":false}'), {
      'chat_id': 'chat-1',
      'count': '2',
      'read': 'false',
    });
  });
}
