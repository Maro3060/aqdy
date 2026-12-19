import 'dart:async';

import 'package:aqdy/features/notifications/data/datasources/notifications_data_source.dart';

/// In-memory stand-in for the notifications endpoints, used until the real
/// data source lands (integration).
///
/// Returns made-up notifications only. Filtering and paging behave like the
/// API contract.
class FakeNotificationsDataSource implements NotificationsDataSource {
  FakeNotificationsDataSource({
    this.delay = Duration.zero,
    this.items = const FakeNotifications._(),
  });

  final Duration delay;
  final FakeNotifications items;

  @override
  Future<Map<String, dynamic>> list({
    required int limit,
    required String? cursor,
  }) async {
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }

    // Decode cursor: position in the full list.
    int offset = 0;
    if (cursor != null) {
      try {
        offset = int.parse(cursor);
      } catch (_) {
        offset = 0;
      }
    }

    final all = items.notifications;
    final start = offset.clamp(0, all.length);
    final end = (start + limit).clamp(0, all.length);
    final pageItems = all.sublist(start, end);
    final hasMore = end < all.length;

    final nextCursor = hasMore ? end.toString() : null;

    return {
      'items': pageItems.map((n) {
        return {
          'notification_id': n['notification_id'],
          'type': n['type'],
          'chat_id': n['chat_id'],
          'title': n['title'],
          'read': n['read'],
          'created_at': n['created_at'],
          if (n['reminder_id'] != null) 'reminder_id': n['reminder_id'],
        };
      }).toList(),
      'unread_count': all.where((n) => n['read'] != true).length,
      'next_cursor': nextCursor,
    };
  }

  @override
  Future<void> markRead(String notificationId) async {
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    // No-op: the fake is stateless. Read state is tracked by the Cubit.
  }

  @override
  Future<void> markAllRead() async {
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    // No-op: the fake is stateless. Read state is tracked by the Cubit.
  }
}

/// Seed data for the fake notifications data source.
class FakeNotifications {
  const FakeNotifications(this.notifications);

  final List<Map<String, Object?>> notifications;

  const FakeNotifications._() : notifications = const [
    {
      'notification_id': 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
      'type': 'analysis_done',
      'chat_id': 'chat-1',
      'title': 'Residential Lease Agreement',
      'read': false,
      'created_at': '2026-12-19T12:00:00Z',
    },
    {
      'notification_id': 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
      'type': 'analysis_failed',
      'chat_id': 'chat-2',
      'title': null,
      'read': false,
      'created_at': '2026-12-19T11:00:00Z',
    },
    {
      'notification_id': 'cccccccc-cccc-4ccc-8ccc-cccccccccccc',
      'type': 'reminder_due',
      'chat_id': 'chat-3',
      'title': 'Ask about the deposit',
      'reminder_id': 'reminder-1',
      'read': true,
      'created_at': '2026-12-19T10:00:00Z',
    },
    {
      'notification_id': 'dddddddd-dddd-4dddd-8dddd-dddddddddddd',
      'type': 'analysis_done',
      'chat_id': 'chat-4',
      'title': 'Employment Contract',
      'read': false,
      'created_at': '2026-12-18T16:30:00Z',
    },
    {
      'notification_id': 'eeeeeeee-eeee-4eeee-8eeee-eeeeeeeeeeee',
      'type': 'analysis_done',
      'chat_id': 'chat-5',
      'title': 'Service Agreement',
      'read': true,
      'created_at': '2026-12-18T09:15:00Z',
    },
  ];
}
