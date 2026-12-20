import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/notifications/data/datasources/notifications_data_source.dart';
import 'package:aqdy/features/notifications/domain/entities/notification_item.dart';
import 'package:aqdy/features/notifications/domain/repositories/notifications_repository.dart';

/// Turns the raw notifications endpoint into domain results.
class NotificationsRepositoryImpl implements NotificationsRepository {
  const NotificationsRepositoryImpl(this._source, this._mapper);

  final NotificationsDataSource _source;
  final FailureMapper _mapper;

  @override
  Future<Result<NotificationPage>> list({
    required int limit,
    required String? cursor,
    required NotificationFilter filter,
  }) async {
    try {
      final json = await _source.list(limit: limit, cursor: cursor);
      return Result.success(_toPage(json, filter));
    } catch (error) {
      return Result.failure(_mapper.map(error));
    }
  }

  @override
  Future<Result<bool>> markRead(String notificationId) async {
    try {
      await _source.markRead(notificationId);
      return const Result.success(true);
    } catch (error) {
      return Result.failure(_mapper.map(error));
    }
  }

  @override
  Future<Result<int>> markAllRead() async {
    try {
      await _source.markAllRead();
      return const Result.success(0);
    } catch (error) {
      return Result.failure(_mapper.map(error));
    }
  }

  static NotificationPage _toPage(Map<String, dynamic> json, NotificationFilter filter) {
    final items = <NotificationItem>[];
    for (final raw in (json['items'] as List? ?? const [])) {
      if (raw is! Map) continue;
      final type = _string(raw['type']);
      if (filter == NotificationFilter.analyses && type != 'analysis_done' && type != 'analysis_failed') {
        continue;
      }
      if (filter == NotificationFilter.reminders && type != 'reminder_due') {
        continue;
      }
      items.add(NotificationItem(
        notificationId: _string(raw['notification_id']),
        type: type,
        chatId: _string(raw['chat_id']),
        title: _optionalString(raw['title']),
        read: _bool(raw['read']),
        createdAt: _parseDateTime(raw['created_at']),
        reminderId: _optionalString(raw['reminder_id']),
      ));
    }
    return NotificationPage(
      items: items,
      unreadCount: (json['unread_count'] as num?)?.toInt() ?? 0,
      nextCursor: _optionalString(json['next_cursor']),
    );
  }

  static String _string(Object? value) => value is String ? value : '';

  static String? _optionalString(Object? value) =>
      value is String && value.isNotEmpty ? value : null;

  static bool _bool(Object? value) => value is bool ? value : false;

  static DateTime _parseDateTime(Object? value) {
    if (value is String) {
      try {
        return DateTime.parse(value).toUtc();
      } catch (_) {}
    }
    return DateTime.now().toUtc();
  }
}
