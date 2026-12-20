import 'package:aqdy/features/notifications/domain/entities/notification_item.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('NotificationItem', () {
    final item = NotificationItem(
      notificationId: 'n-1',
      type: 'analysis_done',
      chatId: 'chat-1',
      title: 'Lease Agreement',
      read: false,
      createdAt: DateTime(2026, 12, 19, 12, 0, 0),
    );

    test('copyWith creates a modified copy', () {
      final updated = item.copyWith(read: true);
      expect(updated.read, isTrue);
      expect(updated.notificationId, 'n-1');
      expect(updated.title, 'Lease Agreement');
    });

    test('equality compares all fields', () {
      final same = NotificationItem(
        notificationId: 'n-1',
        type: 'analysis_done',
        chatId: 'chat-1',
        title: 'Lease Agreement',
        read: false,
        createdAt: DateTime(2026, 12, 19, 12, 0, 0),
      );
      expect(item, same);
    });

    test('inequality differs by any field', () {
      final different = item.copyWith(read: true);
      expect(item, isNot(different));
    });

    test('hashCode is consistent for equal items', () {
      final same = NotificationItem(
        notificationId: 'n-1',
        type: 'analysis_done',
        chatId: 'chat-1',
        title: 'Lease Agreement',
        read: false,
        createdAt: DateTime(2026, 12, 19, 12, 0, 0),
      );
      expect(item.hashCode, same.hashCode);
    });
  });

  group('NotificationPage', () {
    final page = NotificationPage(
      items: [
        NotificationItem(
          notificationId: 'n-1',
          type: 'analysis_done',
          chatId: 'chat-1',
          title: 'Lease',
          read: false,
          createdAt: DateTime(2026, 12, 19, 12, 0, 0),
        ),
      ],
      unreadCount: 1,
      nextCursor: 'cursor-1',
    );

    test('copyWith creates a modified copy', () {
      final updated = page.copyWith(unreadCount: 0);
      expect(updated.unreadCount, 0);
      expect(updated.items.length, 1);
    });

    test('equality compares items, unreadCount, nextCursor', () {
      final same = NotificationPage(
        items: page.items,
        unreadCount: 1,
        nextCursor: 'cursor-1',
      );
      expect(page, same);
    });
  });
}
