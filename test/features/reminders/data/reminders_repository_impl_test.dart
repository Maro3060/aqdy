import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/reminders/data/datasources/fake_reminders_data_source.dart';
import 'package:aqdy/features/reminders/data/datasources/reminders_data_source.dart';
import 'package:aqdy/features/reminders/data/repositories/reminders_repository_impl.dart';
import 'package:aqdy/features/reminders/domain/entities/contract_summary.dart';
import 'package:aqdy/features/reminders/domain/entities/key_date.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder_page.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder_update.dart';
import 'package:aqdy/features/reminders/domain/reminders_failure.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime.utc(2026, 12, 18, 10);

Reminder _reminder() => Reminder(
  reminderId: 'r1',
  name: 'Renewal',
  chatId: 'c1',
  chatTitle: 'Rental contract',
  remindAt: _now.add(const Duration(days: 2)),
  sent: false,
  createdAt: _now,
);

class _StubSource implements RemindersDataSource {
  Object? error;
  ReminderPage page = const ReminderPage(items: []);
  Reminder reminder = _reminder();
  List<ContractSummary> contracts = const [];
  List<KeyDate> keyDates = const [];
  final calls = <String>[];

  Future<T> _answer<T>(T value) async {
    if (error != null) throw error!;
    return value;
  }

  @override
  Future<ReminderPage> getReminders({
    required ReminderStatus status,
    String? cursor,
    int? limit,
  }) {
    calls.add('list:${status.name}:$cursor:$limit');
    return _answer(page);
  }

  @override
  Future<Reminder> createReminder({
    required String name,
    required String chatId,
    required DateTime remindAt,
  }) {
    calls.add('create:$name:$chatId:${remindAt.toIso8601String()}');
    return _answer(reminder);
  }

  @override
  Future<Reminder> updateReminder({
    required String reminderId,
    required ReminderUpdate update,
  }) {
    calls.add(
      'update:$reminderId:${update.name}:${update.remindAt?.toIso8601String()}',
    );
    return _answer(reminder);
  }

  @override
  Future<void> deleteReminder(String reminderId) {
    calls.add('delete:$reminderId');
    return _answer(null);
  }

  @override
  Future<List<ContractSummary>> getContracts() {
    calls.add('contracts');
    return _answer(contracts);
  }

  @override
  Future<List<KeyDate>> getKeyDates(String chatId) {
    calls.add('keyDates:$chatId');
    return _answer(keyDates);
  }
}

void main() {
  late _StubSource source;
  late RemindersRepositoryImpl repository;

  setUp(() {
    source = _StubSource();
    repository = RemindersRepositoryImpl(source, const FailureMapper());
  });

  test('forwards list status, cursor and limit and returns the page', () async {
    final page = ReminderPage(items: [_reminder()], nextCursor: 'next');
    source.page = page;

    final result = await repository.getReminders(
      status: ReminderStatus.past,
      cursor: 'cursor-1',
      limit: 5,
    );

    expect(source.calls, ['list:past:cursor-1:5']);
    expect(result, Result.success(page));
  });

  test('forwards create, update, delete, contracts and key dates', () async {
    final reminder = _reminder();
    final keyDate = KeyDate(
      label: 'Notice period ends',
      date: DateTime(2027, 2, 1),
      kind: KeyDateKind.notice,
    );
    source
      ..reminder = reminder
      ..contracts = const [ContractSummary(chatId: 'c1', title: 'Rental')]
      ..keyDates = [keyDate];

    final future = _now.add(const Duration(days: 3));
    final created = await repository.createReminder(
      name: 'Renewal',
      chatId: 'c1',
      remindAt: future,
    );
    final updated = await repository.updateReminder(
      reminderId: 'r1',
      update: ReminderUpdate(name: 'Renamed', remindAt: future),
    );
    final deleted = await repository.deleteReminder('r1');
    final contracts = await repository.getContracts();
    final keyDates = await repository.getKeyDates('c1');

    expect(created, Result.success(reminder));
    expect(updated, Result.success(reminder));
    expect(deleted, const Result<void>.success(null));
    expect(
      contracts,
      const Result.success([ContractSummary(chatId: 'c1', title: 'Rental')]),
    );
    expect(keyDates, Result.success([keyDate]));
    expect(source.calls, [
      'create:Renewal:c1:${future.toIso8601String()}',
      'update:r1:Renamed:${future.toIso8601String()}',
      'delete:r1',
      'contracts',
      'keyDates:c1',
    ]);
  });

  test('maps a 400 to a validation failure', () async {
    source.error = const ServerException('validation_failed', statusCode: 400);

    expect(
      await repository.getReminders(status: ReminderStatus.upcoming),
      const Result<ReminderPage>.failure(
        RemindersFailure(RemindersError.validation),
      ),
    );
  });

  test('maps a 404 to a not-found failure', () async {
    source.error = const ServerException('not_found', statusCode: 404);

    expect(
      await repository.deleteReminder('missing'),
      const Result<void>.failure(RemindersFailure(RemindersError.notFound)),
    );
  });

  test('maps a network error to a network failure', () async {
    source.error = const NetworkException('offline');

    expect(
      await repository.getContracts(),
      const Result<List<ContractSummary>>.failure(
        RemindersFailure(RemindersError.network),
      ),
    );
  });

  test(
    'maps any other error to a generic failure without leaking it',
    () async {
      source.error = const ServerException('internal', statusCode: 500);

      expect(
        await repository.getKeyDates('c1'),
        const Result<List<KeyDate>>.failure(
          RemindersFailure(RemindersError.generic),
        ),
      );

      source.error = StateError('secret contract text');
      expect(
        await repository.getKeyDates('c1'),
        const Result<List<KeyDate>>.failure(
          RemindersFailure(RemindersError.generic),
        ),
      );
    },
  );

  test('works against the fake source and maps its contract errors', () async {
    final fake = FakeRemindersDataSource(clock: () => _now);
    final real = RemindersRepositoryImpl(fake, const FailureMapper());

    expect(
      await real.createReminder(
        name: 'Renewal',
        chatId: 'unknown',
        remindAt: _now.add(const Duration(days: 1)),
      ),
      const Result<Reminder>.failure(RemindersFailure(RemindersError.notFound)),
    );
    expect(
      await real.getContracts(),
      const Result<List<ContractSummary>>.success([]),
    );
  });
}
