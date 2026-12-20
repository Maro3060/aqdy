/// A single notification item as returned by `GET /v1/notifications`.
///
/// `title` is derived at read time by the backend: contract title for
/// `analysis_done`, null for `analysis_failed`, reminder name for `reminder_due`.
class NotificationItem {
  const NotificationItem({
    required this.notificationId,
    required this.type,
    required this.chatId,
    this.title,
    required this.read,
    required this.createdAt,
    this.reminderId,
  });

  final String notificationId;
  final String type; // analysis_done | analysis_failed | reminder_due
  final String chatId;
  final String? title;
  final bool read;
  final DateTime createdAt;
  final String? reminderId;

  NotificationItem copyWith({
    String? notificationId,
    String? type,
    String? chatId,
    String? title,
    bool? read,
    DateTime? createdAt,
    String? reminderId,
  }) {
    return NotificationItem(
      notificationId: notificationId ?? this.notificationId,
      type: type ?? this.type,
      chatId: chatId ?? this.chatId,
      title: title ?? this.title,
      read: read ?? this.read,
      createdAt: createdAt ?? this.createdAt,
      reminderId: reminderId ?? this.reminderId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NotificationItem &&
          runtimeType == other.runtimeType &&
          notificationId == other.notificationId &&
          type == other.type &&
          chatId == other.chatId &&
          title == other.title &&
          read == other.read &&
          createdAt == other.createdAt &&
          reminderId == other.reminderId;

  @override
  int get hashCode =>
      notificationId.hashCode ^
      type.hashCode ^
      chatId.hashCode ^
      title.hashCode ^
      read.hashCode ^
      createdAt.hashCode ^
      reminderId.hashCode;
}

/// A paged page of notifications from `GET /v1/notifications`.
class NotificationPage {
  const NotificationPage({
    required this.items,
    required this.unreadCount,
    required this.nextCursor,
  });

  final List<NotificationItem> items;
  final int unreadCount;
  final String? nextCursor;

  NotificationPage copyWith({
    List<NotificationItem>? items,
    int? unreadCount,
    String? nextCursor,
  }) {
    return NotificationPage(
      items: items ?? this.items,
      unreadCount: unreadCount ?? this.unreadCount,
      nextCursor: nextCursor ?? this.nextCursor,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NotificationPage &&
          runtimeType == other.runtimeType &&
          _listsEqual(items, other.items) &&
          unreadCount == other.unreadCount &&
          nextCursor == other.nextCursor;

  static bool _listsEqual(List<NotificationItem> a, List<NotificationItem> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode =>
      items.hashCode ^ unreadCount.hashCode ^ nextCursor.hashCode;
}

/// Filter applied client-side on the notifications list.
enum NotificationFilter { all, analyses, reminders }
