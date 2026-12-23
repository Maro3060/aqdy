import 'dart:convert';
import 'dart:ui' show Locale;

import 'package:aqdy/features/reminders/data/reminder_scheduler.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/timezone.dart' as tz;

final _now = DateTime.utc(2026, 12, 22, 10);

Reminder _reminder({
  String id = 'reminder-1',
  String name = 'Renewal deadline',
  String chatId = 'chat-1',
  String? chatTitle = 'Rental contract',
  DateTime? remindAt,
}) => Reminder(
  reminderId: id,
  name: name,
  chatId: chatId,
  chatTitle: chatTitle,
  remindAt: remindAt ?? _now.add(const Duration(hours: 2)),
  sent: false,
  createdAt: _now,
);

void main() {
  late _FakeLocalNotifications notifications;
  late FlutterLocalReminderScheduler scheduler;

  setUp(() {
    notifications = _FakeLocalNotifications();
    scheduler = FlutterLocalReminderScheduler(
      notifications: notifications,
      clock: () => _now,
    );
  });

  test('schedules a future reminder at its remindAt time', () async {
    final reminder = _reminder();

    await scheduler.schedule(reminder);

    final call = notifications.scheduled.single;
    expect(
      call.id,
      FlutterLocalReminderScheduler.notificationIdFor('reminder-1'),
    );
    expect(call.title, 'Reminder');
    expect(call.body, 'Renewal deadline');
    expect(call.scheduledDate.toUtc(), reminder.remindAt);
    expect(call.androidScheduleMode, AndroidScheduleMode.inexactAllowWhileIdle);
    expect(call.notificationDetails.android?.channelId, 'aqdy_reminders');

    final payload = jsonDecode(call.payload!) as Map<String, dynamic>;
    expect(payload, {
      'type': 'reminder_due',
      'chat_id': 'chat-1',
      'reminder_id': 'reminder-1',
    });
    expect(notifications.cancelAllCalls, 0);
  });

  test('uses the current app language for the title', () async {
    var locale = const Locale('ar');
    scheduler = FlutterLocalReminderScheduler(
      notifications: notifications,
      clock: () => _now,
      locale: () => locale,
    );

    await scheduler.schedule(_reminder(id: 'r1'));
    locale = const Locale('en');
    await scheduler.schedule(_reminder(id: 'r2'));

    expect(notifications.scheduled.map((call) => call.title), [
      'تذكير',
      'Reminder',
    ]);
  });

  test('a plugin failure never reaches the caller', () async {
    notifications.failure = StateError('plugin failed');

    await scheduler.schedule(_reminder());
    await scheduler.cancel('reminder-1');
    await scheduler.cancelAll();

    expect(notifications.scheduled, isEmpty);
  });

  test('skips reminders in the past or exactly now', () async {
    await scheduler.schedule(
      _reminder(remindAt: _now.subtract(const Duration(seconds: 1))),
    );
    await scheduler.schedule(_reminder(remindAt: _now));

    expect(notifications.scheduled, isEmpty);
    expect(notifications.cancelled, isEmpty);
  });

  test('uses stable FNV-1a 31-bit notification IDs for reminder UUIDs', () {
    const uuid = '123e4567-e89b-12d3-a456-426614174000';

    final first = FlutterLocalReminderScheduler.notificationIdFor(uuid);
    final second = FlutterLocalReminderScheduler.notificationIdFor(uuid);

    // Known 32-bit FNV-1a hash 0xd02023ff -> 0x40000000 | 0x102023ff.
    expect(first, 0x502023FF);
    expect(first, second);
    expect(
      FlutterLocalReminderScheduler.notificationIdFor(
        '00000000-0000-0000-0000-000000000000',
      ),
      0x7E478ED1,
    );
    expect(
      FlutterLocalReminderScheduler.notificationIdFor(
        '123e4567-e89b-12d3-a456-426614174001',
      ),
      isNot(first),
    );
  });

  test('uses the same stable ID in schedule and cancel', () async {
    const uuid = '123e4567-e89b-12d3-a456-426614174000';
    final expectedId = FlutterLocalReminderScheduler.notificationIdFor(uuid);

    await scheduler.schedule(_reminder(id: uuid));
    expect(notifications.scheduled.single.id, expectedId);

    await scheduler.cancel(uuid);
    expect(notifications.cancelled.single, expectedId);
    expect(notifications.scheduled.single.id, notifications.cancelled.single);
    expect(notifications.cancelAllCalls, 0);
  });

  test('keeps reminder IDs separate from foreground push IDs', () {
    final pushIds = [for (var id = 1; id <= 10000; id++) id];
    final uuids = [
      '00000000-0000-0000-0000-000000000000',
      '123e4567-e89b-12d3-a456-426614174000',
      for (var i = 0; i < 1000; i++)
        '00000000-0000-0000-0000-${i.toRadixString(16).padLeft(12, '0')}',
    ];

    for (final uuid in uuids) {
      final id = FlutterLocalReminderScheduler.notificationIdFor(uuid);
      expect(id, inInclusiveRange(0x40000000, 0x7FFFFFFF));
      expect(id & 0x40000000, 0x40000000);
      expect(pushIds, isNot(contains(id)));
    }
  });

  test(
    'uses the same deterministic ID on a fresh scheduler instance',
    () async {
      final otherNotifications = _FakeLocalNotifications();
      final otherScheduler = FlutterLocalReminderScheduler(
        notifications: otherNotifications,
        clock: () => _now,
      );

      await scheduler.schedule(_reminder());
      await otherScheduler.schedule(_reminder());

      expect(
        notifications.scheduled.single.id,
        otherNotifications.scheduled.single.id,
      );
    },
  );

  test(
    'cancelAll cancels only reminder notifications, including across restarts',
    () async {
      final firstId = FlutterLocalReminderScheduler.notificationIdFor('r1');
      final secondId = FlutterLocalReminderScheduler.notificationIdFor('r2');

      // This scheduler has no in-memory IDs: pending/active discovery simulates
      // a fresh app instance.
      notifications.pending.addAll([
        PendingNotificationRequest(
          firstId,
          'Renewal',
          'Rental contract',
          '{"type":"reminder_due","source":"reminder_scheduler"}',
        ),
        const PendingNotificationRequest(
          7,
          'Analysis ready',
          'Your review is ready.',
          '{"type":"analysis_done","chat_id":"chat-1"}',
        ),
      ]);
      notifications.active.addAll([
        ActiveNotification(
          id: secondId,
          channelId: 'aqdy_reminders',
          title: 'Renewal',
        ),
        const ActiveNotification(
          id: 2,
          channelId: 'aqdy_notifications',
          title: 'Analysis ready',
        ),
      ]);

      await scheduler.cancelAll();

      expect(notifications.cancelled.toSet(), {firstId, secondId});
      expect(notifications.cancelled, isNot(contains(7)));
      expect(notifications.cancelled, isNot(contains(2)));
      expect(notifications.cancelAllCalls, 0);
    },
  );

  test(
    'cancelAll cancels reminders scheduled by this scheduler instance',
    () async {
      await scheduler.schedule(_reminder(id: 'r3'));
      final firstId = FlutterLocalReminderScheduler.notificationIdFor('r3');

      await scheduler.cancelAll();

      expect(notifications.cancelled, [firstId]);
      expect(notifications.cancelAllCalls, 0);
    },
  );
}

final class _ScheduledNotification {
  const _ScheduledNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.scheduledDate,
    required this.notificationDetails,
    required this.androidScheduleMode,
    required this.payload,
  });

  final int id;
  final String? title;
  final String? body;
  final tz.TZDateTime scheduledDate;
  final NotificationDetails notificationDetails;
  final AndroidScheduleMode androidScheduleMode;
  final String? payload;
}

final class _FakeLocalNotifications implements FlutterLocalNotificationsPlugin {
  final scheduled = <_ScheduledNotification>[];
  final cancelled = <int>[];
  final pending = <PendingNotificationRequest>[];
  final active = <ActiveNotification>[];
  int cancelAllCalls = 0;

  /// Thrown by every call when set.
  Object? failure;

  void _maybeFail() {
    if (failure case final failure?) throw failure;
  }

  @override
  Future<void> zonedSchedule({
    required int id,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails notificationDetails,
    required AndroidScheduleMode androidScheduleMode,
    String? title,
    String? body,
    String? payload,
    DateTimeComponents? matchDateTimeComponents,
  }) async {
    _maybeFail();
    scheduled.add(
      _ScheduledNotification(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: notificationDetails,
        androidScheduleMode: androidScheduleMode,
        payload: payload,
      ),
    );
  }

  @override
  Future<void> cancel({required int id, String? tag}) async {
    _maybeFail();
    cancelled.add(id);
  }

  @override
  Future<void> cancelAll() async {
    cancelAllCalls++;
  }

  @override
  Future<List<PendingNotificationRequest>> pendingNotificationRequests() async {
    _maybeFail();
    return List.of(pending);
  }

  @override
  Future<List<ActiveNotification>> getActiveNotifications() async =>
      List.of(active);

  @override
  dynamic noSuchMethod(Invocation invocation) {
    throw UnsupportedError('Unexpected notification plugin call: $invocation');
  }
}
