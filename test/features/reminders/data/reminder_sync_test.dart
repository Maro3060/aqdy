import 'dart:async';

import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/reminders/data/reminder_sync.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder_page.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

/// Holds every schedule call until [gate] completes.
class _SlowScheduler extends FakeReminderScheduler {
  final gate = Completer<void>();

  @override
  Future<void> schedule(Reminder reminder) async {
    await super.schedule(reminder);
    await gate.future;
  }
}

void main() {
  late FakeRemindersRepository repository;
  late FakeReminderScheduler scheduler;

  setUp(() {
    repository = FakeRemindersRepository();
    scheduler = FakeReminderScheduler();
  });

  ReminderSync sync({bool isIos = false}) =>
      ReminderSync(repository, scheduler, isIos: isIos);

  test('loads all upcoming pages, cancels all, then schedules all', () async {
    repository.onGetReminders = (status, cursor, _) => Result.success(
      cursor == null
          ? ReminderPage(
              items: [sampleReminder(id: 'r1')],
              nextCursor: 'c2',
            )
          : ReminderPage(items: [sampleReminder(id: 'r2')]),
    );

    await sync().resync();

    expect(repository.listCalls, [
      (ReminderStatus.upcoming, null, null),
      (ReminderStatus.upcoming, 'c2', null),
    ]);
    expect(scheduler.events, ['cancelAll', 'schedule:r1', 'schedule:r2']);
  });

  test('keeps the scheduled reminders when loading fails', () async {
    repository.onGetReminders = (_, _, _) =>
        const Result.failure(networkRemindersFailure);

    await sync().resync();

    expect(scheduler.events, isEmpty);
  });

  test('schedules only the nearest 60 reminders on iOS', () async {
    repository.onGetReminders = (_, _, _) => Result.success(
      ReminderPage(
        items: [
          for (var i = 69; i >= 0; i--)
            sampleReminder(
              id: 'r$i',
              remindAt: DateTime.utc(2027).add(Duration(days: i)),
            ),
        ],
      ),
    );

    await sync(isIos: true).resync();

    expect(scheduler.scheduled.map((r) => r.reminderId), [
      for (var i = 0; i < 60; i++) 'r$i',
    ]);
  });

  test('clear cancels everything and stops a running resync', () async {
    final slow = _SlowScheduler();
    scheduler = slow;
    repository.onGetReminders = (_, _, _) => Result.success(
      ReminderPage(
        items: [
          sampleReminder(id: 'r1'),
          sampleReminder(id: 'r2'),
        ],
      ),
    );
    final reminders = sync();

    final running = reminders.resync();
    await pumpEventQueue();
    expect(slow.events, ['cancelAll', 'schedule:r1']);

    await reminders.clear();
    slow.gate.complete();
    await running;

    expect(slow.events, ['cancelAll', 'schedule:r1', 'cancelAll']);
  });
}
