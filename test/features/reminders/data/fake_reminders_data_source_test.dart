import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/features/reminders/data/datasources/fake_reminders_data_source.dart';
import 'package:aqdy/features/reminders/domain/entities/contract_summary.dart';
import 'package:aqdy/features/reminders/domain/entities/key_date.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder_update.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime.utc(2026, 12, 18, 10);

Reminder _reminder({
  required String id,
  required DateTime remindAt,
  bool sent = false,
  String chatId = 'c1',
  String name = 'Reminder',
  String? chatTitle = 'Old title',
}) => Reminder(
  reminderId: id,
  name: name,
  chatId: chatId,
  chatTitle: chatTitle,
  remindAt: remindAt,
  sent: sent,
  createdAt: _now,
);

Matcher _throwsServer(int statusCode) => throwsA(
  isA<ServerException>().having(
    (error) => error.statusCode,
    'statusCode',
    statusCode,
  ),
);

void main() {
  late FakeRemindersDataSource source;

  setUp(() {
    source = FakeRemindersDataSource(
      contracts: const [
        ContractSummary(chatId: 'c1', title: 'Rental contract'),
        ContractSummary(chatId: 'c2', title: null),
      ],
      keyDatesByChat: {
        'c1': [
          KeyDate(
            label: 'Notice period ends',
            date: DateTime(2027, 2, 1),
            kind: KeyDateKind.notice,
          ),
        ],
        'c2': const [],
      },
      clock: () => _now,
    );
  });

  test(
    'lists upcoming soonest first and resolves the current chat title',
    () async {
      final seeded = FakeRemindersDataSource(
        contracts: const [ContractSummary(chatId: 'c1', title: 'New title')],
        reminders: [
          _reminder(id: 'later', remindAt: _now.add(const Duration(days: 5))),
          _reminder(
            id: 'overdue',
            remindAt: _now.subtract(const Duration(hours: 1)),
          ),
          _reminder(id: 'early', remindAt: _now.add(const Duration(days: 2))),
          _reminder(
            id: 'past',
            remindAt: _now.add(const Duration(days: 1)),
            sent: true,
          ),
        ],
        clock: () => _now,
      );

      final page = await seeded.getReminders(status: ReminderStatus.upcoming);

      expect(page.items.map((reminder) => reminder.reminderId), [
        'overdue',
        'early',
        'later',
      ]);
      expect(
        page.items.every((reminder) => reminder.chatTitle == 'New title'),
        isTrue,
      );
      expect(page.nextCursor, isNull);
    },
  );

  test('lists past reminders newest first', () async {
    final seeded = FakeRemindersDataSource(
      contracts: const [
        ContractSummary(chatId: 'c1', title: 'Rental contract'),
      ],
      reminders: [
        _reminder(
          id: 'old',
          remindAt: _now.subtract(const Duration(days: 10)),
          sent: true,
        ),
        _reminder(
          id: 'new',
          remindAt: _now.subtract(const Duration(days: 1)),
          sent: true,
        ),
        _reminder(id: 'upcoming', remindAt: _now.add(const Duration(days: 1))),
      ],
      clock: () => _now,
    );

    final page = await seeded.getReminders(status: ReminderStatus.past);

    expect(page.items.map((reminder) => reminder.reminderId), ['new', 'old']);
  });

  test('pages with the cursor until the last page', () async {
    final seeded = FakeRemindersDataSource(
      contracts: const [
        ContractSummary(chatId: 'c1', title: 'Rental contract'),
      ],
      reminders: [
        _reminder(id: 'a', remindAt: _now.add(const Duration(days: 1))),
        _reminder(id: 'b', remindAt: _now.add(const Duration(days: 2))),
        _reminder(id: 'c', remindAt: _now.add(const Duration(days: 3))),
      ],
      clock: () => _now,
    );

    final first = await seeded.getReminders(
      status: ReminderStatus.upcoming,
      limit: 2,
    );
    expect(first.items.map((reminder) => reminder.reminderId), ['a', 'b']);
    expect(first.nextCursor, isNotNull);

    final second = await seeded.getReminders(
      status: ReminderStatus.upcoming,
      cursor: first.nextCursor,
      limit: 2,
    );
    expect(second.items.map((reminder) => reminder.reminderId), ['c']);
    expect(second.nextCursor, isNull);
  });

  test('rejects a bad limit or cursor', () async {
    await expectLater(
      source.getReminders(status: ReminderStatus.upcoming, limit: 0),
      _throwsServer(400),
    );
    await expectLater(
      source.getReminders(status: ReminderStatus.upcoming, limit: 51),
      _throwsServer(400),
    );
    await expectLater(
      source.getReminders(status: ReminderStatus.upcoming, cursor: 'nope'),
      _throwsServer(400),
    );
    await expectLater(
      source.getReminders(status: ReminderStatus.upcoming, cursor: '-1'),
      _throwsServer(400),
    );
  });

  test('creates a reminder for a known contract, trimmed and in UTC', () async {
    final localFuture = _now.add(const Duration(days: 3)).toLocal();

    final created = await source.createReminder(
      name: '  Renewal  ',
      chatId: 'c1',
      remindAt: localFuture,
    );

    expect(created.reminderId, isNotEmpty);
    expect(created.name, 'Renewal');
    expect(created.chatId, 'c1');
    expect(created.chatTitle, 'Rental contract');
    expect(created.remindAt, _now.add(const Duration(days: 3)));
    expect(created.remindAt.isUtc, isTrue);
    expect(created.sent, isFalse);
    expect(created.createdAt, _now);

    final listed = await source.getReminders(status: ReminderStatus.upcoming);
    expect(listed.items.single, created);
  });

  test('gives each created reminder its own id', () async {
    final first = await source.createReminder(
      name: 'First',
      chatId: 'c1',
      remindAt: _now.add(const Duration(days: 1)),
    );
    final second = await source.createReminder(
      name: 'Second',
      chatId: 'c1',
      remindAt: _now.add(const Duration(days: 2)),
    );

    expect(first.reminderId, isNot(second.reminderId));
  });

  test('rejects invalid names and non-future times on create', () async {
    for (final name in ['', '   ', 'a' * 101]) {
      await expectLater(
        source.createReminder(
          name: name,
          chatId: 'c1',
          remindAt: _now.add(const Duration(days: 1)),
        ),
        _throwsServer(400),
      );
    }

    for (final remindAt in [_now, _now.subtract(const Duration(seconds: 1))]) {
      await expectLater(
        source.createReminder(
          name: 'Payment',
          chatId: 'c1',
          remindAt: remindAt,
        ),
        _throwsServer(400),
      );
    }
  });

  test('rejects missing and unknown contracts on create', () async {
    final future = _now.add(const Duration(days: 1));
    await expectLater(
      source.createReminder(
        name: 'Payment',
        chatId: 'unknown',
        remindAt: future,
      ),
      _throwsServer(404),
    );
    await expectLater(
      source.createReminder(name: 'Payment', chatId: '  ', remindAt: future),
      _throwsServer(400),
    );
  });

  test('a name-only edit keeps a sent reminder sent', () async {
    final seeded = FakeRemindersDataSource(
      contracts: const [
        ContractSummary(chatId: 'c1', title: 'Rental contract'),
      ],
      reminders: [
        _reminder(
          id: 'sent',
          remindAt: _now.subtract(const Duration(days: 1)),
          sent: true,
        ),
      ],
      clock: () => _now,
    );

    final updated = await seeded.updateReminder(
      reminderId: 'sent',
      update: const ReminderUpdate(name: '  Renamed  '),
    );

    expect(updated.name, 'Renamed');
    expect(updated.sent, isTrue);
    expect(updated.remindAt, _now.subtract(const Duration(days: 1)));
  });

  test('a new remind_at makes a sent reminder upcoming again', () async {
    final seeded = FakeRemindersDataSource(
      contracts: const [
        ContractSummary(chatId: 'c1', title: 'Rental contract'),
      ],
      reminders: [
        _reminder(
          id: 'sent',
          remindAt: _now.subtract(const Duration(days: 1)),
          sent: true,
        ),
      ],
      clock: () => _now,
    );
    final next = _now.add(const Duration(days: 4));

    final updated = await seeded.updateReminder(
      reminderId: 'sent',
      update: ReminderUpdate(remindAt: next.toLocal()),
    );

    expect(updated.sent, isFalse);
    expect(updated.remindAt, next);
    expect(updated.remindAt.isUtc, isTrue);
    final upcoming = await seeded.getReminders(status: ReminderStatus.upcoming);
    expect(upcoming.items.single.reminderId, 'sent');
  });

  test('rejects invalid edits and unknown reminders', () async {
    final seeded = FakeRemindersDataSource(
      contracts: const [
        ContractSummary(chatId: 'c1', title: 'Rental contract'),
      ],
      reminders: [
        _reminder(id: 'r1', remindAt: _now.add(const Duration(days: 1))),
      ],
      clock: () => _now,
    );

    await expectLater(
      seeded.updateReminder(
        reminderId: 'r1',
        update: const ReminderUpdate(name: ''),
      ),
      _throwsServer(400),
    );
    await expectLater(
      seeded.updateReminder(
        reminderId: 'r1',
        update: ReminderUpdate(remindAt: _now),
      ),
      _throwsServer(400),
    );
    await expectLater(
      seeded.updateReminder(reminderId: 'r1', update: const ReminderUpdate()),
      _throwsServer(400),
    );
    await expectLater(
      seeded.updateReminder(
        reminderId: 'missing',
        update: const ReminderUpdate(name: 'New'),
      ),
      _throwsServer(404),
    );

    final unchanged = await seeded.getReminders(
      status: ReminderStatus.upcoming,
    );
    expect(unchanged.items.single.name, 'Reminder');
  });

  test('deletes a reminder and reports unknown ids', () async {
    await expectLater(source.deleteReminder('missing'), _throwsServer(404));

    final created = await source.createReminder(
      name: 'Payment',
      chatId: 'c1',
      remindAt: _now.add(const Duration(days: 1)),
    );
    await source.deleteReminder(created.reminderId);

    final listed = await source.getReminders(status: ReminderStatus.upcoming);
    expect(listed.items, isEmpty);
    await expectLater(
      source.deleteReminder(created.reminderId),
      _throwsServer(404),
    );
  });

  test('returns contracts from GET /v1/chats in order', () async {
    expect(await source.getContracts(), const [
      ContractSummary(chatId: 'c1', title: 'Rental contract'),
      ContractSummary(chatId: 'c2', title: null),
    ]);
  });

  test(
    'returns key dates for a known chat and empty when there are none',
    () async {
      expect(await source.getKeyDates('c1'), [
        KeyDate(
          label: 'Notice period ends',
          date: DateTime(2027, 2, 1),
          kind: KeyDateKind.notice,
        ),
      ]);
      expect(await source.getKeyDates('c2'), isEmpty);
      await expectLater(source.getKeyDates('unknown'), _throwsServer(404));
    },
  );
}
