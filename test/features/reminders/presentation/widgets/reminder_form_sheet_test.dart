import 'dart:async';

import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/reminders/domain/entities/contract_summary.dart';
import 'package:aqdy/features/reminders/domain/entities/key_date.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder_update.dart';
import 'package:aqdy/features/reminders/domain/reminders_failure.dart';
import 'package:aqdy/features/reminders/presentation/cubit/reminder_form_cubit.dart';
import 'package:aqdy/features/reminders/presentation/widgets/reminder_form_sheet.dart';
import 'package:aqdy/shared/widgets/app_primary_button.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_localized.dart';

final _now = DateTime(2026, 12, 18, 8);
const _rental = ContractSummary(chatId: 'c1', title: 'Rental contract');
const _untitled = ContractSummary(chatId: 'c2', title: null);

DateTime _local(int year, int month, int day, [int hour = 9, int minute = 0]) =>
    DateTime(year, month, day, hour, minute);

String _dateText(DateTime date, {String locale = 'en'}) =>
    DateFormat.yMMMd(locale).format(date);

String _timeText(DateTime date, {String locale = 'en'}) =>
    DateFormat.jm(locale).format(date);

Future<ReminderFormCubit> _openSheet(
  WidgetTester tester,
  FakeRemindersRepository repository, {
  Reminder? initial,
  String language = 'en',
  Brightness brightness = Brightness.light,
}) async {
  final cubit = ReminderFormCubit(
    repository,
    initial: initial,
    clock: () => _now,
  );
  addTearDown(cubit.close);
  await pumpLocalizedApp(
    tester,
    _SheetHost(cubit: cubit),
    language: language,
    brightness: brightness,
  );
  await tester.tap(find.text('open sheet'));
  await tester.pumpAndSettle();
  return cubit;
}

Finder _nameField() => find.descendant(
  of: find.byKey(const Key('reminder-name-field')),
  matching: find.byType(TextField),
);

String _nameText(WidgetTester tester) =>
    tester.widget<TextField>(_nameField()).controller!.text;

Future<void> _selectContract(WidgetTester tester, String title) async {
  await tester.tap(find.byKey(const Key('contract-dropdown')));
  await tester.pumpAndSettle();
  await tester.tap(find.text(title).last);
  await tester.pumpAndSettle();
}

Future<void> _tapSubmit(WidgetTester tester) async {
  final submit = find.byKey(const Key('reminder-form-submit'));
  await tester.ensureVisible(submit);
  await tester.pumpAndSettle();
  await tester.tap(submit);
  await tester.pumpAndSettle();
}

Future<void> _pickDate(WidgetTester tester, String day) async {
  await tester.tap(find.byKey(const Key('date-field')));
  await tester.pumpAndSettle();
  final dialog = find.byType(DatePickerDialog);
  expect(dialog, findsOneWidget);
  await tester.tap(find.descendant(of: dialog, matching: find.text(day)));
  await tester.pumpAndSettle();
  await tester.tap(find.descendant(of: dialog, matching: find.text('OK')));
  await tester.pumpAndSettle();
}

void main() {
  late FakeRemindersRepository repository;

  setUp(() {
    repository = FakeRemindersRepository()
      ..onGetContracts = (() => const Result.success([_rental, _untitled]));
  });

  testWidgets('create mode shows the fields with today at 09:00 defaults', (
    tester,
  ) async {
    await _openSheet(tester, repository);

    expect(find.text('New reminder'), findsOneWidget);
    expect(find.text('Reminder name'), findsOneWidget);
    expect(find.text('Select contract'), findsOneWidget);
    expect(find.text('Date'), findsOneWidget);
    expect(find.text('Time'), findsOneWidget);
    expect(find.byKey(const Key('contract-dropdown')), findsOneWidget);
    expect(find.byKey(const Key('contract-locked-field')), findsNothing);
    expect(find.text(_dateText(_local(2026, 12, 18))), findsOneWidget);
    expect(find.text(_timeText(_local(2026, 12, 18, 9))), findsOneWidget);
    expect(find.text('Create reminder'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.byTooltip('Close'), findsOneWidget);
    expect(repository.getContractsCalls, 1);
    expect(repository.keyDateCalls, isEmpty);
  });

  testWidgets(
    'choosing a contract shows suggestions that prefill name and date',
    (tester) async {
      final suggestions = [
        KeyDate(
          label: 'Renewal date',
          date: DateTime(2027, 1, 15),
          kind: KeyDateKind.renewal,
        ),
        KeyDate(
          label: 'Notice deadline',
          date: DateTime(2027, 1, 10),
          kind: KeyDateKind.notice,
        ),
      ];
      repository.onGetKeyDates = (_) => Result.success(suggestions);
      await _openSheet(tester, repository);

      await _selectContract(tester, 'Rental contract');

      expect(repository.keyDateCalls, ['c1']);
      expect(find.text('Renewal date'), findsOneWidget);
      expect(find.text('Notice deadline'), findsOneWidget);

      await tester.tap(find.text('Renewal date'));
      await tester.pumpAndSettle();

      expect(_nameText(tester), 'Renewal date');
      expect(find.text(_dateText(_local(2027, 1, 15))), findsOneWidget);
      expect(find.text(_timeText(_local(2026, 12, 18, 9))), findsOneWidget);

      await _tapSubmit(tester);

      expect(repository.createCalls, [
        ('Renewal date', 'c1', _local(2027, 1, 15).toUtc()),
      ]);
      expect(find.byType(ReminderFormSheet), findsNothing);
    },
  );

  testWidgets(
    'suggestions with the same label get unique keys and apply their own date',
    (tester) async {
      repository.onGetKeyDates = (_) => Result.success([
        KeyDate(
          label: 'Payment date',
          date: DateTime(2027, 1, 10),
          kind: KeyDateKind.payment,
        ),
        KeyDate(
          label: 'Payment date',
          date: DateTime(2027, 1, 20),
          kind: KeyDateKind.payment,
        ),
      ]);
      final cubit = await _openSheet(tester, repository);

      await _selectContract(tester, 'Rental contract');

      expect(tester.takeException(), isNull);
      final chips = tester
          .widgetList<ActionChip>(find.byType(ActionChip))
          .toList();
      expect(chips.map((chip) => chip.key), const [
        ValueKey('suggestion-0-Payment date'),
        ValueKey('suggestion-1-Payment date'),
      ]);

      await tester.tap(find.text('Payment date').last);
      await tester.pumpAndSettle();

      expect(cubit.state.name, 'Payment date');
      expect(cubit.state.scheduledAt, _local(2027, 1, 20));
    },
  );

  testWidgets('untitled contracts show the fallback label in the dropdown', (
    tester,
  ) async {
    await _openSheet(tester, repository);

    await tester.tap(find.byKey(const Key('contract-dropdown')));
    await tester.pumpAndSettle();

    expect(find.text('Untitled contract'), findsOneWidget);
  });

  testWidgets('empty create shows the name and contract errors', (
    tester,
  ) async {
    await _openSheet(tester, repository);

    await _tapSubmit(tester);

    expect(find.text('Enter a reminder name'), findsOneWidget);
    expect(find.text('Choose a contract'), findsOneWidget);
    expect(find.text('Choose a date and time in the future'), findsNothing);
    expect(repository.createCalls, isEmpty);
    expect(find.byType(ReminderFormSheet), findsOneWidget);
  });

  testWidgets('a past date shows the future-date error on submit', (
    tester,
  ) async {
    await _openSheet(tester, repository);
    await tester.enterText(_nameField(), 'Renewal');
    await tester.pump();
    await _selectContract(tester, 'Rental contract');

    await _pickDate(tester, '17');
    expect(find.text(_dateText(_local(2026, 12, 17))), findsOneWidget);

    await _tapSubmit(tester);

    expect(find.text('Choose a date and time in the future'), findsOneWidget);
    expect(repository.createCalls, isEmpty);
  });

  testWidgets('the time picker updates the time and submit sends UTC', (
    tester,
  ) async {
    final cubit = await _openSheet(tester, repository);
    await tester.enterText(_nameField(), 'Renewal');
    await tester.pump();
    await _selectContract(tester, 'Rental contract');

    await tester.tap(find.byKey(const Key('time-field')));
    await tester.pumpAndSettle();
    final dialog = find.byType(TimePickerDialog);
    expect(dialog, findsOneWidget);
    await tester.tap(find.byIcon(Icons.keyboard_outlined));
    await tester.pumpAndSettle();
    final inputs = find.descendant(
      of: dialog,
      matching: find.byType(TextField),
    );
    expect(inputs, findsNWidgets(2));
    await tester.enterText(inputs.at(0), '10');
    await tester.enterText(inputs.at(1), '30');
    await tester.pump();
    await tester.tap(find.descendant(of: dialog, matching: find.text('OK')));
    await tester.pumpAndSettle();

    expect(cubit.state.scheduledAt, _local(2026, 12, 18, 10, 30));
    expect(find.text(_timeText(_local(2026, 12, 18, 10, 30))), findsOneWidget);

    await _tapSubmit(tester);

    expect(repository.createCalls, [
      ('Renewal', 'c1', _local(2026, 12, 18, 10, 30).toUtc()),
    ]);
    expect(find.byType(ReminderFormSheet), findsNothing);
  });

  testWidgets('edit mode prefills, locks the contract and saves unchanged', (
    tester,
  ) async {
    final reminder = sampleReminder(
      id: 'r1',
      name: 'Pay rent',
      chatId: 'c1',
      chatTitle: 'Rental contract',
      remindAt: _local(2026, 12, 1).toUtc(),
      sent: true,
    );
    repository.onGetKeyDates = (_) => Result.success([
      KeyDate(
        label: 'Payment date',
        date: DateTime(2026, 12, 25),
        kind: KeyDateKind.payment,
      ),
    ]);

    await _openSheet(tester, repository, initial: reminder);

    expect(find.text('Edit reminder'), findsOneWidget);
    expect(_nameText(tester), 'Pay rent');
    expect(find.byKey(const Key('contract-dropdown')), findsNothing);
    expect(find.byKey(const Key('contract-locked-field')), findsOneWidget);
    expect(find.text('Rental contract'), findsOneWidget);
    expect(find.text('Payment date'), findsOneWidget);
    expect(find.widgetWithText(AppPrimaryButton, 'Save'), findsOneWidget);
    expect(find.text('Create reminder'), findsNothing);
    expect(repository.getContractsCalls, 0);
    expect(repository.keyDateCalls, ['c1']);

    await _tapSubmit(tester);

    expect(repository.updateCalls, isEmpty);
    expect(find.byType(ReminderFormSheet), findsNothing);
  });

  testWidgets('edit sends only a changed name in the PATCH', (tester) async {
    final reminder = sampleReminder(
      id: 'r1',
      name: 'Pay rent',
      chatId: 'c1',
      chatTitle: 'Rental contract',
      remindAt: _local(2026, 12, 1).toUtc(),
      sent: true,
    );
    await _openSheet(tester, repository, initial: reminder);

    await tester.enterText(_nameField(), 'Rent due');
    await tester.pump();
    await _tapSubmit(tester);

    expect(repository.updateCalls, [
      ('r1', const ReminderUpdate(name: 'Rent due')),
    ]);
    expect(find.byType(ReminderFormSheet), findsNothing);
  });

  testWidgets('edit changing the date sends the new UTC remind_at', (
    tester,
  ) async {
    final reminder = sampleReminder(
      id: 'r1',
      name: 'Pay rent',
      chatId: 'c1',
      chatTitle: 'Rental contract',
      remindAt: _local(2026, 12, 1).toUtc(),
      sent: true,
    );
    await _openSheet(tester, repository, initial: reminder);

    await _pickDate(tester, '25');
    await _tapSubmit(tester);

    expect(repository.updateCalls, [
      ('r1', ReminderUpdate(remindAt: _local(2026, 12, 25).toUtc())),
    ]);
    expect(repository.updateCalls.single.$2.name, isNull);
    expect(find.byType(ReminderFormSheet), findsNothing);
  });

  testWidgets('Cancel and Close dismiss the sheet without submitting', (
    tester,
  ) async {
    await _openSheet(tester, repository);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(ReminderFormSheet), findsNothing);

    await tester.tap(find.text('open sheet'));
    await tester.pumpAndSettle();
    expect(find.byType(ReminderFormSheet), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(ReminderFormSheet), findsNothing);

    expect(repository.createCalls, isEmpty);
    expect(repository.updateCalls, isEmpty);
  });

  testWidgets('a contracts failure shows an error and Try again reloads', (
    tester,
  ) async {
    var calls = 0;
    repository.onGetContracts = () {
      calls++;
      return calls == 1
          ? const Result.failure(networkRemindersFailure)
          : const Result.success([_rental]);
    };
    await _openSheet(tester, repository);

    expect(find.text("Couldn't load contracts"), findsOneWidget);
    expect(find.byKey(const Key('contract-dropdown')), findsNothing);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(repository.getContractsCalls, 2);
    expect(find.text("Couldn't load contracts"), findsNothing);
    expect(find.byKey(const Key('contract-dropdown')), findsOneWidget);
  });

  testWidgets('a submit failure keeps the sheet open with the error', (
    tester,
  ) async {
    repository.onCreateReminder = (_, _, _) =>
        const Result.failure(networkRemindersFailure);
    final cubit = await _openSheet(tester, repository);
    await tester.enterText(_nameField(), 'Renewal');
    await tester.pump();
    await _selectContract(tester, 'Rental contract');

    await _tapSubmit(tester);

    expect(
      find.text('No connection. Check your internet and try again'),
      findsOneWidget,
    );
    expect(cubit.state.submitError, RemindersError.network);
    expect(find.byType(ReminderFormSheet), findsOneWidget);
  });

  testWidgets('the sheet cannot be dismissed while a submit is in flight', (
    tester,
  ) async {
    final pending = _PendingCreateRepository()
      ..onGetContracts = (() => const Result.success([_rental]));
    final cubit = await _openSheet(tester, pending);
    await tester.enterText(_nameField(), 'Renewal');
    await tester.pump();
    await _selectContract(tester, 'Rental contract');

    final submit = find.byKey(const Key('reminder-form-submit'));
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pump();

    expect(cubit.state.submitting, isTrue);
    expect(find.byType(ReminderFormSheet), findsOneWidget);

    // Barrier tap, system back, drag and the sheet buttons must not close it.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.byType(ReminderFormSheet), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ReminderFormSheet), findsOneWidget);

    final sheet = find.byType(ReminderFormSheet);
    await tester.drag(sheet, const Offset(0, 400), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(sheet, findsOneWidget);

    await tester.tap(find.text('Cancel'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(sheet, findsOneWidget);

    pending.complete(
      Result.success(sampleReminder(id: 'new', name: 'Renewal', chatId: 'c1')),
    );
    await tester.pumpAndSettle();

    expect(cubit.state.submitted, isTrue);
    expect(find.byType(ReminderFormSheet), findsNothing);
  });

  testWidgets('renders in Arabic dark mode', (tester) async {
    await _openSheet(
      tester,
      repository,
      language: 'ar',
      brightness: Brightness.dark,
    );

    expect(find.text('تذكير جديد'), findsOneWidget);
    expect(find.text('اسم التذكير'), findsOneWidget);
    expect(find.text('اختر العقد'), findsOneWidget);
    expect(find.text('إنشاء تذكير'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(ReminderFormSheet))),
      TextDirection.rtl,
    );
    expect(tester.takeException(), isNull);
  });
}

class _PendingCreateRepository extends FakeRemindersRepository {
  final _completer = Completer<Result<Reminder>>();

  @override
  Future<Result<Reminder>> createReminder({
    required String name,
    required String chatId,
    required DateTime remindAt,
  }) {
    createCalls.add((name, chatId, remindAt));
    return _completer.future;
  }

  void complete(Result<Reminder> result) => _completer.complete(result);
}

class _SheetHost extends StatelessWidget {
  const _SheetHost({required this.cubit});

  final ReminderFormCubit cubit;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => showReminderFormSheet(context, cubit: cubit),
            child: const Text('open sheet'),
          ),
        ),
      ),
    );
  }
}
