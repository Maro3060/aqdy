import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder_page.dart';
import 'package:aqdy/features/reminders/domain/reminders_failure.dart';
import 'package:aqdy/features/reminders/presentation/cubit/reminders_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/collect.dart';
import '../../helpers/fakes.dart';

void main() {
  late FakeRemindersRepository repository;
  late FakeReminderScheduler scheduler;
  late RemindersCubit cubit;

  setUp(() {
    repository = FakeRemindersRepository();
    scheduler = FakeReminderScheduler();
    cubit = RemindersCubit(repository, scheduler);
  });

  tearDown(() => cubit.close());

  test('loads upcoming reminders by default', () async {
    final items = [
      sampleReminder(id: 'r1'),
      sampleReminder(id: 'r2', remindAt: DateTime.utc(2027, 1, 2, 9)),
    ];
    repository.onGetReminders = (_, _, _) =>
        Result.success(ReminderPage(items: items, nextCursor: 'next'));

    final states = await collect(cubit, cubit.load);

    expect(repository.listCalls, [(ReminderStatus.upcoming, null, null)]);
    expect(states, [
      const RemindersLoading(status: ReminderStatus.upcoming),
      RemindersLoaded(
        status: ReminderStatus.upcoming,
        items: items,
        nextCursor: 'next',
      ),
    ]);
  });

  test('switching to past loads the past list', () async {
    repository.onGetReminders = (status, _, _) => Result.success(
      ReminderPage(
        items: status == ReminderStatus.past
            ? [sampleReminder(id: 'past', sent: true)]
            : [sampleReminder(id: 'upcoming')],
      ),
    );
    await cubit.load();

    final states = await collect(
      cubit,
      () => cubit.selectStatus(ReminderStatus.past),
    );

    expect(repository.listCalls.last, (ReminderStatus.past, null, null));
    expect(states, [
      const RemindersLoading(status: ReminderStatus.past),
      RemindersLoaded(
        status: ReminderStatus.past,
        items: [sampleReminder(id: 'past', sent: true)],
      ),
    ]);
  });

  test(
    'loadMore appends the next page and clears the cursor at the end',
    () async {
      repository.onGetReminders = (status, cursor, _) => Result.success(
        cursor == null
            ? ReminderPage(
                items: [sampleReminder(id: 'r1')],
                nextCursor: 'cursor-2',
              )
            : ReminderPage(items: [sampleReminder(id: 'r2')]),
      );
      await cubit.load();

      final states = await collect(cubit, cubit.loadMore);

      expect(repository.listCalls, [
        (ReminderStatus.upcoming, null, null),
        (ReminderStatus.upcoming, 'cursor-2', null),
      ]);
      expect(states.first, isA<RemindersLoaded>());
      expect((states.first as RemindersLoaded).loadingMore, isTrue);
      expect(
        cubit.state,
        RemindersLoaded(
          status: ReminderStatus.upcoming,
          items: [
            sampleReminder(id: 'r1'),
            sampleReminder(id: 'r2'),
          ],
        ),
      );
    },
  );

  test(
    'a paging failure keeps the loaded items and reports the error',
    () async {
      repository.onGetReminders = (status, cursor, _) => cursor == null
          ? Result.success(
              ReminderPage(
                items: [sampleReminder(id: 'r1')],
                nextCursor: 'cursor-2',
              ),
            )
          : const Result.failure(networkRemindersFailure);
      await cubit.load();

      await cubit.loadMore();

      expect(
        cubit.state,
        RemindersLoaded(
          status: ReminderStatus.upcoming,
          items: [sampleReminder(id: 'r1')],
          nextCursor: 'cursor-2',
          loadMoreError: RemindersError.network,
        ),
      );
    },
  );

  test('loadMore does nothing on the last page', () async {
    repository.onGetReminders = (_, _, _) =>
        Result.success(ReminderPage(items: [sampleReminder(id: 'r1')]));
    await cubit.load();

    await cubit.loadMore();

    expect(repository.listCalls, hasLength(1));
  });

  test('refresh reloads the current status from the first page', () async {
    repository.onGetReminders = (status, _, _) =>
        Result.success(ReminderPage(items: [sampleReminder(id: status.name)]));
    await cubit.load();
    await cubit.selectStatus(ReminderStatus.past);

    await cubit.refresh();

    expect(repository.listCalls, [
      (ReminderStatus.upcoming, null, null),
      (ReminderStatus.past, null, null),
      (ReminderStatus.past, null, null),
    ]);
    expect(
      cubit.state,
      RemindersLoaded(
        status: ReminderStatus.past,
        items: [sampleReminder(id: 'past')],
      ),
    );
  });

  test(
    'refreshSilently reloads the current status without a loading state',
    () async {
      var calls = 0;
      repository.onGetReminders = (status, _, _) {
        calls++;
        return Result.success(
          ReminderPage(
            items: [
              sampleReminder(
                id: calls == 1 ? 'old' : 'new',
                name: calls == 1 ? 'Old title' : 'New title',
              ),
            ],
          ),
        );
      };
      await cubit.load();

      final states = await collect(cubit, cubit.refreshSilently);

      expect(repository.listCalls, [
        (ReminderStatus.upcoming, null, null),
        (ReminderStatus.upcoming, null, null),
      ]);
      expect(states, [
        RemindersLoaded(
          status: ReminderStatus.upcoming,
          items: [sampleReminder(id: 'new', name: 'New title')],
        ),
      ]);
    },
  );

  test(
    'refreshSilently keeps the loaded items when the request fails',
    () async {
      var calls = 0;
      repository.onGetReminders = (_, _, _) {
        calls++;
        return calls == 1
            ? Result.success(
                ReminderPage(
                  items: [sampleReminder(id: 'r1', name: 'Keep me')],
                ),
              )
            : const Result.failure(networkRemindersFailure);
      };
      await cubit.load();

      final states = await collect(cubit, cubit.refreshSilently);

      expect(states, isEmpty);
      expect(
        cubit.state,
        RemindersLoaded(
          status: ReminderStatus.upcoming,
          items: [sampleReminder(id: 'r1', name: 'Keep me')],
        ),
      );
    },
  );

  test('an initial load failure exposes the error', () async {
    repository.onGetReminders = (_, _, _) =>
        const Result.failure(networkRemindersFailure);

    await cubit.load();

    expect(
      cubit.state,
      const RemindersLoadFailure(
        status: ReminderStatus.upcoming,
        error: RemindersError.network,
      ),
    );
  });

  test('delete removes the reminder from the loaded list', () async {
    repository.onGetReminders = (_, _, _) => Result.success(
      ReminderPage(
        items: [
          sampleReminder(id: 'r1'),
          sampleReminder(id: 'r2', remindAt: DateTime.utc(2027, 1, 2, 9)),
        ],
      ),
    );
    await cubit.load();

    final error = await cubit.deleteReminder('r1');

    expect(error, isNull);
    expect(repository.deleteCalls, ['r1']);
    expect(scheduler.cancelled, ['r1']);
    expect(scheduler.scheduled, isEmpty);
    expect(
      cubit.state,
      RemindersLoaded(
        status: ReminderStatus.upcoming,
        items: [
          sampleReminder(id: 'r2', remindAt: DateTime.utc(2027, 1, 2, 9)),
        ],
      ),
    );
  });

  test('a delete failure keeps the items and returns the error', () async {
    final item = sampleReminder(id: 'r1');
    repository
      ..onGetReminders = ((_, _, _) =>
          Result.success(ReminderPage(items: [item])))
      ..onDeleteReminder = ((_) =>
          const Result.failure(networkRemindersFailure));
    await cubit.load();

    final error = await cubit.deleteReminder('r1');

    expect(error, RemindersError.network);
    expect(scheduler.cancelled, isEmpty);
    expect(scheduler.scheduled, isEmpty);
    expect(
      cubit.state,
      RemindersLoaded(status: ReminderStatus.upcoming, items: [item]),
    );
  });

  test('resync loads all upcoming pages, cancels all, then schedules all', () async {
    final first = sampleReminder(id: 'r1');
    final second = sampleReminder(id: 'r2');
    repository.onGetReminders = (status, cursor, limit) {
      if (cursor == null) {
        return Result.success(
          ReminderPage(items: [first], nextCursor: 'c2'),
        );
      }
      return Result.success(ReminderPage(items: [second]));
    };

    await cubit.resyncScheduledReminders();

    expect(repository.listCalls, hasLength(2));
    expect(scheduler.cancelAllCalls, 1);
    expect(scheduler.scheduled.map((r) => r.reminderId), ['r1', 'r2']);
    expect(scheduler.events, ['cancelAll', 'schedule:r1', 'schedule:r2']);
  });

  test('resync does not cancel or schedule when loading fails', () async {
    repository.onGetReminders = (_, _, _) =>
        const Result.failure(networkRemindersFailure);

    await cubit.resyncScheduledReminders();

    expect(scheduler.cancelAllCalls, 0);
    expect(scheduler.scheduled, isEmpty);
  });
}
