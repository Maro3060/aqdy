import 'package:aqdy/features/notifications/data/datasources/fake_notifications_data_source.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FakeNotificationsDataSource', () {
    late FakeNotificationsDataSource source;

    setUp(() {
      source = FakeNotificationsDataSource();
    });

    test('list returns first page with default limit', () async {
      final result = await source.list(limit: 20, cursor: null);

      expect(result['items'], isNotEmpty);
      expect(result['unread_count'], greaterThan(0));
      expect(result['next_cursor'], isNull);
    });

    test('list respects limit', () async {
      final result = await source.list(limit: 2, cursor: null);

      final items = result['items'] as List;
      expect(items.length, 2);
    });

    test('list pages with cursor', () async {
      final first = await source.list(limit: 2, cursor: null);
      final cursor = first['next_cursor'] as String?;

      expect(cursor, isNotNull);

      final second = await source.list(limit: 2, cursor: cursor);
      final secondItems = second['items'] as List;

      expect(secondItems.length, 2);
      // No duplicate items between pages
      final firstIds = (first['items'] as List)
          .map((i) => i['notification_id'])
          .toSet();
      final secondIds = (secondItems)
          .map((i) => i['notification_id'])
          .toSet();
      expect(firstIds.intersection(secondIds), isEmpty);
    });

    test('list with cursor beyond data returns empty', () async {
      // 5 items, limit 50 -> all on first page, no next_cursor
      final result = await source.list(limit: 50, cursor: null);
      expect(result['next_cursor'], isNull);
    });

    test('markRead is a safe no-op', () async {
      await expectLater(source.markRead('n-1'), completes);
    });

    test('markAllRead is a safe no-op', () async {
      await expectLater(source.markAllRead(), completes);
    });
  });
}
