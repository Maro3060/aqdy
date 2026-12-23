import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/reminders/domain/entities/contract_summary.dart';
import 'package:aqdy/features/reminders/domain/entities/key_date.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder_update.dart';
import 'package:aqdy/features/reminders/domain/reminder_validation.dart';
import 'package:aqdy/features/reminders/domain/reminders_failure.dart';
import 'package:aqdy/features/reminders/presentation/cubit/reminder_form_cubit.dart';
import 'package:aqdy/features/reminders/presentation/cubit/reminder_form_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/collect.dart';
import '../../helpers/fakes.dart';

void main() {
  const rental = ContractSummary(chatId: 'c1', title: 'Rental contract');
  late FakeRemindersRepository repository;
  late FakeReminderScheduler scheduler;
  late DateTime now;

  setUp(() {
    repository = FakeRemindersRepository();
    scheduler = FakeReminderScheduler();
    now = DateTime(2027, 3, 10, 8);
  });

  ReminderFormCubit build({Reminder? initial, DateTime? clock}) {
    final cubit = ReminderFormCubit(
      repository,
      scheduler: scheduler,
      initial: initial,
      clock: () => clock ?? now,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  test(
    'create starts at the next upcoming local 09:00 without contracts yet',
    () {
      final cubit = build();

      final state = cubit.state;
      expect(state.mode, ReminderFormMode.create);
      expect(state.name, isEmpty);
      expect(state.scheduledAt, DateTime(2027, 3, 10, 9));
      expect(state.scheduledAt.isUtc, isFalse);
      expect(state.selectedChatId, isNull);
      expect(state.contracts, isEmpty);
      expect(state.contractsLoading, isFalse);
      expect(state.submitting, isFalse);
    },
  );

  test('create defaults to tomorrow 09:00 when today 09:00 has passed', () {
    final cubit = build(clock: DateTime(2027, 3, 10, 10, 30));

    expect(cubit.state.scheduledAt, DateTime(2027, 3, 11, 9));
    expect(cubit.state.scheduledAt.isUtc, isFalse);
  });

  test('create defaults to tomorrow 09:00 when the clock is exactly 09:00', () {
    final cubit = build(clock: DateTime(2027, 3, 10, 9));

    expect(cubit.state.scheduledAt, DateTime(2027, 3, 11, 9));
  });

  test('create rolls the 09:00 default over month and year boundaries', () {
    final monthEnd = build(clock: DateTime(2027, 1, 31, 10));
    final yearEnd = build(clock: DateTime(2027, 12, 31, 10));
    final newYearBeforeNine = build(clock: DateTime(2028, 1, 1, 8, 59));

    expect(monthEnd.state.scheduledAt, DateTime(2027, 2, 1, 9));
    expect(yearEnd.state.scheduledAt, DateTime(2028, 1, 1, 9));
    expect(newYearBeforeNine.state.scheduledAt, DateTime(2028, 1, 1, 9));
  });

  test('load fetches the active contracts for the dropdown', () async {
    final cubit = build();
    const contracts = [rental, ContractSummary(chatId: 'c2', title: null)];
    repository.onGetContracts = () => const Result.success(contracts);

    final states = await collect(cubit, cubit.load);

    expect(repository.getContractsCalls, 1);
    expect(states.first.contractsLoading, isTrue);
    expect(cubit.state.contracts, contracts);
    expect(cubit.state.contractsLoading, isFalse);
    expect(cubit.state.contractsError, isNull);
    expect(cubit.state.selectedChatId, isNull);
  });

  test('a contracts failure is kept and can be retried', () async {
    final cubit = build();
    repository.onGetContracts = () =>
        const Result.failure(networkRemindersFailure);
    await cubit.load();

    expect(cubit.state.contractsError, RemindersError.network);
    expect(cubit.state.contractsLoading, isFalse);
    expect(cubit.state.contracts, isEmpty);

    repository.onGetContracts = () => const Result.success([rental]);
    final states = await collect(cubit, cubit.load);

    expect(states.first.contractsError, isNull);
    expect(states.first.contractsLoading, isTrue);
    expect(cubit.state.contractsError, isNull);
    expect(cubit.state.contracts, const [rental]);
    expect(repository.getContractsCalls, 2);
  });

  test('selecting a contract loads its key date suggestions', () async {
    final cubit = build();
    final dates = [
      KeyDate(
        label: 'Renewal date',
        date: DateTime(2027, 4, 1),
        kind: KeyDateKind.renewal,
      ),
      KeyDate(
        label: 'Notice deadline',
        date: DateTime(2027, 3, 20),
        kind: KeyDateKind.notice,
      ),
    ];
    repository.onGetKeyDates = (chatId) =>
        Result.success(chatId == 'c1' ? dates : const []);

    final states = await collect(cubit, () => cubit.selectContract('c1'));

    expect(repository.keyDateCalls, ['c1']);
    expect(states.first.selectedChatId, 'c1');
    expect(states.first.suggestionsLoading, isTrue);
    expect(states.first.suggestions, isEmpty);
    expect(cubit.state.selectedChatId, 'c1');
    expect(cubit.state.suggestionsLoading, isFalse);
    expect(cubit.state.suggestions, dates);

    await cubit.selectContract('c2');
    expect(repository.keyDateCalls, ['c1', 'c2']);
    expect(cubit.state.selectedChatId, 'c2');
    expect(cubit.state.suggestions, isEmpty);
  });

  test(
    'a key date failure leaves the contract chosen without suggestions',
    () async {
      final cubit = build();
      repository.onGetKeyDates = (_) =>
          const Result.failure(networkRemindersFailure);

      await cubit.selectContract('c1');

      expect(cubit.state.selectedChatId, 'c1');
      expect(cubit.state.suggestions, isEmpty);
      expect(cubit.state.suggestionsLoading, isFalse);
    },
  );

  test(
    'applying a suggestion fills the name and date and keeps the time',
    () async {
      final cubit = build();
      final suggestion = KeyDate(
        label: 'Renewal date',
        date: DateTime(2027, 5, 1),
        kind: KeyDateKind.renewal,
      );
      repository.onGetKeyDates = (_) => Result.success([suggestion]);
      await cubit.selectContract('c1');

      cubit.applySuggestion(suggestion);
      expect(cubit.state.name, 'Renewal date');
      expect(cubit.state.scheduledAt, DateTime(2027, 5, 1, 9));

      cubit
        ..setDate(DateTime(2027, 4, 2))
        ..setTime(hour: 14, minute: 30)
        ..applySuggestion(suggestion);

      expect(cubit.state.name, 'Renewal date');
      expect(cubit.state.scheduledAt, DateTime(2027, 5, 1, 14, 30));
    },
  );

  test(
    'applying a suggestion truncates a label longer than the name limit',
    () {
      final cubit = build();
      final longLabel = 'A' * (maxReminderNameLength + 25);
      cubit.applySuggestion(
        KeyDate(
          label: longLabel,
          date: DateTime(2027, 5, 1),
          kind: KeyDateKind.renewal,
        ),
      );

      expect(cubit.state.name, 'A' * maxReminderNameLength);
      expect(cubit.state.name.length, maxReminderNameLength);
      expect(validateReminderName(cubit.state.name), isNull);

      final exactLimit = 'B' * maxReminderNameLength;
      cubit.applySuggestion(
        KeyDate(
          label: exactLimit,
          date: DateTime(2027, 5, 2),
          kind: KeyDateKind.renewal,
        ),
      );
      expect(cubit.state.name, exactLimit);
    },
  );

  test('setting the date or time keeps the other half', () {
    final cubit = build();

    cubit.setDate(DateTime(2027, 3, 20, 15, 45));
    expect(cubit.state.scheduledAt, DateTime(2027, 3, 20, 9));

    cubit.setTime(hour: 18, minute: 5);
    expect(cubit.state.scheduledAt, DateTime(2027, 3, 20, 18, 5));
  });

  test(
    'edit prefills the reminder, locks the contract and loads its suggestions',
    () async {
      final remindAt = DateTime(2027, 1, 5, 6, 30).toUtc();
      final initial = sampleReminder(
        id: 'r1',
        name: 'Pay rent',
        chatId: 'c1',
        chatTitle: 'Rental contract',
        remindAt: remindAt,
      );
      final dates = [
        KeyDate(
          label: 'Payment date',
          date: DateTime(2027, 1, 10),
          kind: KeyDateKind.payment,
        ),
      ];
      repository.onGetKeyDates = (_) => Result.success(dates);
      final cubit = build(initial: initial, clock: DateTime(2027, 1, 1, 12));

      final state = cubit.state;
      expect(state.mode, ReminderFormMode.edit);
      expect(state.name, 'Pay rent');
      expect(state.scheduledAt, DateTime(2027, 1, 5, 6, 30));
      expect(state.selectedChatId, 'c1');
      expect(state.contracts, const [rental]);
      expect(state.contractsLoading, isFalse);
      expect(state.contractsError, isNull);

      await cubit.selectContract('c2');
      expect(cubit.state.selectedChatId, 'c1');

      await cubit.load();

      expect(repository.getContractsCalls, 0);
      expect(repository.keyDateCalls, ['c1']);
      expect(cubit.state.suggestions, dates);
      expect(cubit.state.selectedChatId, 'c1');
      expect(cubit.state.mode, ReminderFormMode.edit);
    },
  );

  test(
    'submit validates name, contract and future date before calling the API',
    () async {
      final cubit = build(clock: DateTime(2027, 3, 10, 12))
        ..setDate(DateTime(2027, 3, 10));

      final states = await collect(cubit, cubit.submit);

      final state = cubit.state;
      expect(state.nameError, ReminderNameError.empty);
      expect(state.contractError, ReminderContractError.required);
      expect(state.dateTimeError, ReminderDateTimeError.notFuture);
      expect(state.submitting, isFalse);
      expect(state.submitted, isFalse);
      expect(state.submitError, isNull);
      expect(repository.createCalls, isEmpty);
      expect(repository.updateCalls, isEmpty);
      expect(states, isNotEmpty);
      expect(states.last, state);
    },
  );

  test(
    'editing fields clears their errors and a long name is rejected',
    () async {
      final cubit = build(clock: DateTime(2027, 3, 10, 12));
      await cubit.submit();

      cubit.nameChanged('a' * 101);
      expect(cubit.state.nameError, isNull);
      expect(cubit.state.contractError, ReminderContractError.required);

      await cubit.submit();
      expect(cubit.state.nameError, ReminderNameError.tooLong);
      expect(cubit.state.contractError, ReminderContractError.required);

      cubit.nameChanged('Renewal');
      expect(cubit.state.nameError, isNull);
      repository.onGetKeyDates = (_) => const Result.success([]);
      await cubit.selectContract('c1');
      expect(cubit.state.contractError, isNull);
      cubit.setDate(DateTime(2027, 3, 11));
      expect(cubit.state.dateTimeError, isNull);

      await cubit.submit();
      expect(cubit.state.submitted, isTrue);
      expect(repository.createCalls, hasLength(1));
    },
  );

  test(
    'create submits the trimmed name, chosen contract and UTC time',
    () async {
      final cubit = build();
      repository.onGetContracts = () => const Result.success([rental]);
      repository.onGetKeyDates = (_) => const Result.success([]);
      await cubit.load();
      await cubit.selectContract('c1');
      cubit
        ..nameChanged('  Renewal  ')
        ..setDate(DateTime(2027, 3, 12))
        ..setTime(hour: 14, minute: 45);

      final states = await collect(cubit, cubit.submit);

      final expectedRemindAt = DateTime(2027, 3, 12, 14, 45).toUtc();
      expect(repository.createCalls, [('Renewal', 'c1', expectedRemindAt)]);
      expect(repository.createCalls.single.$3.isUtc, isTrue);
      expect(repository.updateCalls, isEmpty);
      expect(states.any((state) => state.submitting), isTrue);
      expect(cubit.state.submitting, isFalse);
      expect(cubit.state.submitted, isTrue);
      expect(cubit.state.submitError, isNull);
    },
  );

  test('create success schedules the created reminder', () async {
    final cubit = build();
    repository.onGetContracts = () => Result.success([rental]);
    repository.onGetKeyDates = (_) => Result.success([]);
    repository.onCreateReminder = (_, _, _) => Result.success(
      sampleReminder(id: 'r1', remindAt: DateTime.utc(2027, 4, 1, 9)),
    );
    await cubit.load();
    await cubit.selectContract('c1');
    cubit.nameChanged('Renewal');
    cubit.setDate(DateTime(2027, 4, 1));
    cubit.setTime(hour: 9, minute: 0);

    await cubit.submit();

    expect(scheduler.scheduled, hasLength(1));
    expect(scheduler.scheduled.single.reminderId, 'r1');
    expect(scheduler.cancelled, isEmpty);
  });

  test('create failure does not schedule', () async {
    final cubit = build();
    repository.onGetContracts = () => Result.success([rental]);
    repository.onGetKeyDates = (_) => Result.success([]);
    repository.onCreateReminder = (_, _, _) =>
        const Result.failure(networkRemindersFailure);
    await cubit.load();
    await cubit.selectContract('c1');
    cubit.nameChanged('Renewal');

    await cubit.submit();

    expect(scheduler.scheduled, isEmpty);
    expect(scheduler.cancelled, isEmpty);
    expect(cubit.state.submitted, isFalse);
  });

  test(
    'update success cancels the old and schedules the updated reminder',
    () async {
      final cubit = build(
        initial: sampleReminder(
          id: 'r1',
          name: 'Old',
          remindAt: DateTime.utc(2027, 4, 1, 9),
        ),
      );
    repository.onGetKeyDates = (_) => Result.success([]);
    repository.onUpdateReminder = (id, _) => Result.success(
      sampleReminder(
        id: id,
        name: 'New',
        remindAt: DateTime.utc(2027, 5, 1, 9),
      ),
    );
    cubit.nameChanged('New');

      await cubit.submit();

      expect(scheduler.cancelled, ['r1']);
      expect(scheduler.scheduled, hasLength(1));
      expect(scheduler.scheduled.single.reminderId, 'r1');
      expect(scheduler.scheduled.single.name, 'New');
    },
  );

  test('update failure does not cancel or schedule', () async {
    final cubit = build(
      initial: sampleReminder(
        id: 'r1',
        name: 'Old',
        remindAt: DateTime.utc(2027, 4, 1, 9),
      ),
    );
    repository.onGetKeyDates = (_) => Result.success([]);
    repository.onUpdateReminder = (_, _) =>
        const Result.failure(networkRemindersFailure);
    cubit.nameChanged('New');

    await cubit.submit();

    expect(scheduler.cancelled, isEmpty);
    expect(scheduler.scheduled, isEmpty);
    expect(cubit.state.submitted, isFalse);
  });

  test('a create failure keeps the form open with the mapped error and allows retry', () async {
    final cubit = build();
    repository.onGetContracts = () => const Result.success([rental]);
    repository.onGetKeyDates = (_) => const Result.success([]);
    repository.onCreateReminder = (_, _, _) =>
        const Result.failure(networkRemindersFailure);
    await cubit.load();
    await cubit.selectContract('c1');
    cubit.nameChanged('Renewal');

    await cubit.submit();

    expect(cubit.state.submitted, isFalse);
    expect(cubit.state.submitting, isFalse);
    expect(cubit.state.submitError, RemindersError.network);
    expect(cubit.state.name, 'Renewal');
    expect(cubit.state.selectedChatId, 'c1');

    repository.onCreateReminder = null;
    cubit.setTime(hour: 10, minute: 0);
    expect(cubit.state.submitError, isNull);
    await cubit.submit();

    expect(cubit.state.submitted, isTrue);
    expect(cubit.state.submitError, isNull);
    expect(repository.createCalls, hasLength(2));
  });

  test('edit with no changes succeeds without a PATCH', () async {
    final cubit = build(
      initial: sampleReminder(
        id: 'r1',
        name: 'Pay rent',
        remindAt: DateTime(2027, 2, 1, 9).toUtc(),
      ),
      clock: DateTime(2026, 12, 18, 10),
    );

    await cubit.submit();

    expect(repository.updateCalls, isEmpty);
    expect(cubit.state.submitted, isTrue);
    expect(cubit.state.submitting, isFalse);
  });

  test('edit sends only the changed name and keeps a past remind_at out of the PATCH', () async {
    final cubit = build(
      initial: sampleReminder(
        id: 'r1',
        name: 'Pay rent',
        remindAt: DateTime(2026, 12, 1, 9).toUtc(),
        sent: true,
      ),
      clock: DateTime(2026, 12, 18, 10),
    );

    cubit.nameChanged('  Rent due  ');
    await cubit.submit();

    expect(repository.updateCalls, [
      ('r1', const ReminderUpdate(name: 'Rent due')),
    ]);
    expect(cubit.state.submitted, isTrue);
  });

  test('editing a reminder with non-minute seconds preserves its time when only the name changes', () async {
    final remindAt = DateTime.utc(2027, 1, 5, 6, 30, 45, 123);
    final cubit = build(
      initial: sampleReminder(id: 'r1', name: 'Pay rent', remindAt: remindAt),
      clock: DateTime(2027, 1, 1, 12),
    );
    expect(cubit.state.scheduledAt, remindAt.toLocal());

    cubit.nameChanged('Rent due');
    await cubit.submit();

    expect(repository.updateCalls, [
      ('r1', const ReminderUpdate(name: 'Rent due')),
    ]);
    expect(cubit.state.submitted, isTrue);
  });

  test('editing the date of a reminder with non-minute seconds keeps its time of day', () async {
    final remindAt = DateTime.utc(2027, 1, 5, 6, 30, 45, 123);
    final cubit = build(
      initial: sampleReminder(id: 'r1', name: 'Pay rent', remindAt: remindAt),
      clock: DateTime(2027, 1, 1, 12),
    );

    cubit.setDate(DateTime(2027, 1, 6));
    await cubit.submit();

    final local = remindAt.toLocal();
    final expected = DateTime(
      local.year,
      local.month,
      6,
      local.hour,
      local.minute,
      local.second,
      local.millisecond,
      local.microsecond,
    ).toUtc();
    expect(repository.updateCalls, [
      ('r1', ReminderUpdate(remindAt: expected)),
    ]);
  });

  test(
    're-picking the same time keeps the existing seconds of an edited reminder',
    () async {
      final remindAt = DateTime.utc(2027, 1, 5, 6, 30, 45, 123);
      final cubit = build(
        initial: sampleReminder(id: 'r1', name: 'Pay rent', remindAt: remindAt),
        clock: DateTime(2027, 1, 1, 12),
      );
      final local = remindAt.toLocal();

      cubit
        ..nameChanged('Rent due')
        ..setTime(hour: local.hour, minute: local.minute);
      await cubit.submit();

      expect(cubit.state.scheduledAt, local);
      expect(repository.updateCalls, [
        ('r1', const ReminderUpdate(name: 'Rent due')),
      ]);
      expect(cubit.state.submitted, isTrue);
    },
  );

  test(
    'edit validates a newly chosen date and time is in the future',
    () async {
      final cubit = build(
        initial: sampleReminder(
          id: 'r1',
          name: 'Pay rent',
          remindAt: DateTime(2026, 12, 1, 9).toUtc(),
          sent: true,
        ),
        clock: DateTime(2026, 12, 18, 10),
      );

      cubit.setDate(DateTime(2026, 12, 17));
      await cubit.submit();

      expect(repository.updateCalls, isEmpty);
      expect(cubit.state.dateTimeError, ReminderDateTimeError.notFuture);
      expect(cubit.state.submitted, isFalse);

      cubit.setDate(DateTime(2026, 12, 20));
      expect(cubit.state.dateTimeError, isNull);
      await cubit.submit();

      final expected = DateTime(2026, 12, 20, 9).toUtc();
      expect(repository.updateCalls, [
        ('r1', ReminderUpdate(remindAt: expected)),
      ]);
      expect(repository.updateCalls.single.$2.name, isNull);
      expect(repository.updateCalls.single.$2.remindAt!.isUtc, isTrue);
      expect(cubit.state.submitted, isTrue);
    },
  );

  test('an edit failure keeps the modal open with the mapped error', () async {
    repository.onUpdateReminder = (_, _) =>
        const Result.failure(networkRemindersFailure);
    final cubit = build(
      initial: sampleReminder(
        id: 'r1',
        name: 'Pay rent',
        remindAt: DateTime(2027, 1, 1, 9).toUtc(),
      ),
      clock: DateTime(2026, 12, 18, 10),
    );
    cubit.nameChanged('Rent due');

    await cubit.submit();

    expect(cubit.state.submitted, isFalse);
    expect(cubit.state.submitError, RemindersError.network);
    expect(cubit.state.name, 'Rent due');
    expect(cubit.state.submitting, isFalse);
    expect(repository.updateCalls, hasLength(1));
  });
}
