import 'dart:convert';
import 'dart:developer';
import 'dart:ui' show Locale;

import 'package:aqdy/core/services/notifications/firebase_push_client.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder.dart';
import 'package:aqdy/features/reminders/l10n/generated/reminders_l10n.dart';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

/// Schedules local notifications for reminders.
///
/// Kept as a small interface so feature code and unit tests can replace the
/// platform-backed implementation with a fake.
abstract interface class ReminderScheduler {
  /// Schedules [reminder] at [Reminder.remindAt].
  ///
  /// Reminders whose time is not in the future are skipped.
  Future<void> schedule(Reminder reminder);

  /// Cancels the notification for [reminderId], if any.
  Future<void> cancel(String reminderId);

  /// Cancels all reminder notifications without touching other notifications
  /// shown by the app.
  Future<void> cancelAll();
}

/// [ReminderScheduler] backed by the app's shared
/// [FlutterLocalNotificationsPlugin].
///
/// The plugin is initialized once during app startup by the core push setup
/// (`FirebasePushClient` through `PushService.start`). This scheduler reuses
/// that initialized plugin and never calls `initialize()` itself, so the
/// existing notification-tap callback is not replaced.
///
/// A plugin failure is logged by type and never thrown: the reminder itself is
/// already saved on the server.
final class FlutterLocalReminderScheduler implements ReminderScheduler {
  FlutterLocalReminderScheduler({
    FlutterLocalNotificationsPlugin? notifications,
    DateTime Function()? clock,
    Locale Function()? locale,
  }) : _notifications = notifications ?? FlutterLocalNotificationsPlugin(),
       _clock = clock ?? DateTime.now,
       _locale = locale ?? _defaultLocale;

  static Locale _defaultLocale() => const Locale('en');

  static const _channelId = 'aqdy_reminders';
  static const _channelName = 'Aqdy';
  static const _notificationSource = 'reminder_scheduler';
  static const _notificationType = 'reminder_due';

  // Reminder IDs always have bit 30 set, confining them to
  // [0x40000000, 0x7FFFFFFF]. Foreground push notifications start at ID 1
  // and increment, so the two ranges are separate in practice.
  static const _idBase = 0x40000000;
  static const _idHashMask = 0x3FFFFFFF;
  static const _idMax = 0x7FFFFFFF;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  final FlutterLocalNotificationsPlugin _notifications;
  final DateTime Function() _clock;

  /// The app language when a reminder is scheduled.
  final Locale Function() _locale;
  final Set<int> _scheduledIds = <int>{};

  /// The deterministic notification ID for [reminderId].
  ///
  /// Hashes the reminder UUID with 32-bit FNV-1a and places the low 30 bits
  /// in the high half of the positive 32-bit ID space:
  /// `0x40000000 | (hash & 0x3FFFFFFF)`. The same reminder ID always maps to
  /// the same ID, so rescheduling replaces its pending notification and
  /// [cancel] targets that same notification.
  ///
  /// FNV-1a is not collision-free, so two different reminders could
  /// theoretically map to the same 30-bit value. With the expected small
  /// number of reminders per device the probability is negligible, but a
  /// collision would make the two share one notification slot. A future
  /// persistent ID registry could eliminate that edge case if needed.
  static int notificationIdFor(String reminderId) {
    var hash = 0x811c9dc5;
    for (final byte in utf8.encode(reminderId)) {
      hash = ((hash ^ byte) * 0x01000193) & 0xFFFFFFFF;
    }
    return _idBase | (hash & _idHashMask);
  }

  @override
  Future<void> schedule(Reminder reminder) => _guard(() async {
    final remindAt = reminder.remindAt.toUtc();
    if (!remindAt.isAfter(_clock().toUtc())) return;

    final id = notificationIdFor(reminder.reminderId);
    await _notifications.zonedSchedule(
      id: id,
      title: lookupRemindersL10n(_locale()).notificationTitle,
      body: reminder.name,
      scheduledDate: tz.TZDateTime.from(remindAt, tz.UTC),
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: encodePushPayload({
        'type': _notificationType,
        'chat_id': reminder.chatId,
        'reminder_id': reminder.reminderId,
      }),
    );
    _scheduledIds.add(id);
  });

  @override
  Future<void> cancel(String reminderId) => _guard(() async {
    final id = notificationIdFor(reminderId);
    await _notifications.cancel(id: id);
    _scheduledIds.remove(id);
  });

  @override
  Future<void> cancelAll() => _guard(() async {
    // Never call plugin.cancelAll(): that would also remove FCM foreground
    // notifications and any other notification shown by the app.
    final ids = <int>{..._scheduledIds};

    // Pending and active notifications also cover reminders scheduled before
    // the app was restarted, when this instance's in-memory set is empty.
    for (final request in await _notifications.pendingNotificationRequests()) {
      if (_isReminderNotification(id: request.id, payload: request.payload)) {
        ids.add(request.id);
      }
    }
    for (final active in await _notifications.getActiveNotifications()) {
      final id = active.id;
      if (id != null &&
          _isReminderNotification(
            id: id,
            payload: active.payload,
            channelId: active.channelId,
          )) {
        ids.add(id);
      }
    }

    _scheduledIds.clear();
    for (final id in ids) {
      await _notifications.cancel(id: id);
    }
  });

  static Future<void> _guard(Future<void> Function() call) async {
    try {
      await call();
    } catch (error) {
      // Type only: the message could hold the reminder's name.
      log('${error.runtimeType}', name: 'ReminderScheduler');
    }
  }

  static bool _isReminderNotification({
    required int id,
    String? payload,
    String? channelId,
  }) {
    if (channelId == _channelId) return true;
    if (id >= _idBase && id <= _idMax) return true;
    if (payload == null || payload.isEmpty) return false;
    try {
      final decoded = jsonDecode(payload);
      return decoded is Map<String, dynamic> &&
          decoded['source'] == _notificationSource;
    } catch (_) {
      return false;
    }
  }
}
