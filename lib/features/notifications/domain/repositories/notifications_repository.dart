import 'package:aqdy/core/error/result.dart';

import 'package:aqdy/features/notifications/domain/entities/notification_item.dart';

/// Notifications feed: list, mark read, mark all read.
abstract interface class NotificationsRepository {
  /// Fetches a page of notifications. Pass `cursor` for pagination; pass `null`
  /// for page one. Filter is applied client-side by [filter].
  Future<Result<NotificationPage>> list({
    required int limit,
    required String? cursor,
    required NotificationFilter filter,
  });

  /// Marks a single notification as read. Returns `true` if it was unread.
  Future<Result<bool>> markRead(String notificationId);

  /// Marks all notifications as read. Returns the number newly marked.
  Future<Result<int>> markAllRead();
}
