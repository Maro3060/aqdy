import 'dart:async';

import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/core/services/notifications/push_service.dart';
import 'package:aqdy/features/reminders/domain/entities/contract_summary.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder_page.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder_update.dart';
import 'package:aqdy/features/reminders/presentation/cubit/reminder_form_cubit.dart';
import 'package:aqdy/features/reminders/presentation/cubit/reminders_cubit.dart';
import 'package:aqdy/features/reminders/presentation/pages/reminders_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_localized.dart';

final _now = DateTime(2026, 12, 18, 8);
const _rental = ContractSummary(chatId: 'c1', title: 'Rental contract');

DateTime _local(int year, int month, int day, [int hour = 9, int minute = 0]) =>
    DateTime(year, month, day, hour, minute);

String _cardDate(DateTime utc) =>
    DateFormat.yMMMd('en').add_jm().format(utc.toLocal());

class _Harness {
  _Harness(this.cubit, this.repository, this.openedContracts, this.formCubits);

  final RemindersCubit cubit;
  final FakeRemindersRepository repository;
  final List<String> openedContracts;
  final List<ReminderFormCubit> formCubits;
}

Future<_Harness> _pumpPage(
  WidgetTester tester, {
  required FakeRemindersRepository repository,
  String language = 'en',
  Brightness brightness = Brightness.light,
  DateTime Function()? clock,
  Stream<PushMessageData>? foregroundMessages,
}) async {
  final cubit = RemindersCubit(repository);
  addTearDown(cubit.close);
  final openedContracts = <String>[];
  final formCubits = <ReminderFormCubit>[];
  await pumpLocalizedApp(
    tester,
    BlocProvider.value(
      value: cubit,
      child: RemindersPage(
        onOpenContract: openedContracts.add,
        clock: clock ?? () => _now,
        foregroundMessages: foregroundMessages,
        formCubitBuilder: (initial) {
          final form = ReminderFormCubit(
            repository,
            initial: initial,
            clock: clock ?? () => _now,
          );
          formCubits.add(form);
          return form;
        },
      ),
    ),
    language: language,
    brightness: brightness,
  );
  return _Harness(cubit, repository, openedContracts, formCubits);
}

Future<void> _tapMenuAction(WidgetTester tester, String action) async {
  await tester.tap(find.byTooltip('More options').first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(action));
  await tester.pumpAndSettle();
}

Finder _formNameField() => find.descendant(
  of: find.byKey(const Key('reminder-name-field')),
  matching: find.byType(TextField),
);

Future<void> _submitForm(WidgetTester tester) async {
  final submit = find.byKey(const Key('reminder-form-submit'));
  await tester.ensureVisible(submit);
  await tester.pumpAndSettle();
  await tester.tap(submit);
  await tester.pumpAndSettle();
}

void main() {
  late FakeRemindersRepository repository;

  setUp(() {
    repository = FakeRemindersRepository();
  });

  testWidgets('loads upcoming reminders with tabs, cards and status pills', (
    tester,
  ) async {
    final first = sampleReminder(
      id: 'r1',
      name: 'Renewal notice',
      chatTitle: 'Rental contract',
      remindAt: _local(2026, 12, 23, 8).toUtc(),
    );
    final second = sampleReminder(
      id: 'r2',
      name: 'Due fee',
      chatTitle: 'Lease annex',
      remindAt: _local(2026, 12, 18, 7).toUtc(),
    );
    repository.onGetReminders = (_, _, _) =>
        Result.success(ReminderPage(items: [first, second]));

    await _pumpPage(tester, repository: repository);

    expect(repository.listCalls, [(ReminderStatus.upcoming, null, null)]);
    expect(find.text('Upcoming'), findsOneWidget);
    expect(find.text('Past'), findsOneWidget);
    expect(find.text('Renewal notice'), findsOneWidget);
    expect(find.text('Due fee'), findsOneWidget);
    expect(find.text('In 5 days'), findsOneWidget);
    expect(find.text('Due now'), findsOneWidget);
    expect(find.text('Linked contract'), findsNWidgets(2));
    expect(find.text('Rental contract'), findsOneWidget);
    expect(find.text('Lease annex'), findsOneWidget);
    expect(find.text(_cardDate(first.remindAt)), findsOneWidget);
    expect(find.text('Create reminder'), findsOneWidget);
  });

  testWidgets('returning to the foreground refreshes the current list', (
    tester,
  ) async {
    var refreshed = false;
    repository.onGetReminders = (_, _, _) => Result.success(
      ReminderPage(
        items: [
          refreshed
              ? sampleReminder(id: 'r1', name: 'Updated reminder')
              : sampleReminder(id: 'r1', name: 'Original reminder'),
        ],
      ),
    );

    await _pumpPage(tester, repository: repository);
    expect(find.text('Original reminder'), findsOneWidget);

    refreshed = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(repository.listCalls, [
      (ReminderStatus.upcoming, null, null),
      (ReminderStatus.upcoming, null, null),
    ]);
    expect(find.text('Updated reminder'), findsOneWidget);
    expect(find.text('Original reminder'), findsNothing);
  });

  testWidgets('a foreground reminder_due push refreshes the current list', (
    tester,
  ) async {
    final pushes = StreamController<PushMessageData>.broadcast();
    addTearDown(pushes.close);
    var refreshed = false;
    repository.onGetReminders = (_, _, _) => Result.success(
      ReminderPage(
        items: [
          sampleReminder(
            id: 'r1',
            name: refreshed ? 'Updated reminder' : 'Original reminder',
          ),
        ],
      ),
    );

    await _pumpPage(
      tester,
      repository: repository,
      foregroundMessages: pushes.stream,
    );
    expect(find.text('Original reminder'), findsOneWidget);

    pushes.add(const PushMessageData(data: {'type': 'analysis_done'}));
    await tester.pumpAndSettle();
    expect(repository.listCalls, hasLength(1));
    expect(find.text('Original reminder'), findsOneWidget);

    refreshed = true;
    pushes.add(
      const PushMessageData(
        data: {'type': 'reminder_due', 'reminder_id': 'r1'},
      ),
    );
    await tester.pumpAndSettle();

    expect(repository.listCalls, [
      (ReminderStatus.upcoming, null, null),
      (ReminderStatus.upcoming, null, null),
    ]);
    expect(find.text('Updated reminder'), findsOneWidget);
    expect(find.text('Original reminder'), findsNothing);
  });

  testWidgets('a failed automatic refresh keeps the loaded cards', (
    tester,
  ) async {
    var calls = 0;
    repository.onGetReminders = (_, _, _) {
      calls++;
      return calls == 2
          ? const Result.failure(networkRemindersFailure)
          : Result.success(
              ReminderPage(
                items: [
                  sampleReminder(
                    id: 'r1',
                    name: calls == 1 ? 'Original reminder' : 'Updated reminder',
                  ),
                ],
              ),
            );
    };

    await _pumpPage(tester, repository: repository);
    expect(find.text('Original reminder'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(repository.listCalls, hasLength(2));
    expect(find.text('Original reminder'), findsOneWidget);
    expect(
      find.text('No connection. Check your internet and try again'),
      findsNothing,
    );

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(repository.listCalls, hasLength(3));
    expect(find.text('Updated reminder'), findsOneWidget);
    expect(find.text('Original reminder'), findsNothing);
  });

  testWidgets('blank contract titles fall back to Untitled contract', (
    tester,
  ) async {
    repository.onGetReminders = (_, _, _) => Result.success(
      ReminderPage(
        items: [
          sampleReminder(id: 'r1', name: 'No title', chatTitle: null),
          sampleReminder(id: 'r2', name: 'Empty title', chatTitle: ''),
        ],
      ),
    );

    await _pumpPage(tester, repository: repository);

    expect(find.text('No title'), findsOneWidget);
    expect(find.text('Empty title'), findsOneWidget);
    expect(find.text('Untitled contract'), findsNWidgets(2));
  });

  testWidgets('status labels update while the page stays open', (tester) async {
    var now = _local(2026, 12, 18, 8);
    repository.onGetReminders = (_, _, _) => Result.success(
      ReminderPage(
        items: [
          sampleReminder(
            id: 'r1',
            name: 'Renewal notice',
            remindAt: _local(2026, 12, 18, 8, 5).toUtc(),
          ),
        ],
      ),
    );

    await _pumpPage(tester, repository: repository, clock: () => now);
    expect(find.text('In 5 minutes'), findsOneWidget);

    now = _local(2026, 12, 18, 8, 6);
    await tester.pump(const Duration(minutes: 1));
    await tester.pump();

    expect(find.text('Due now'), findsOneWidget);
    expect(find.text('In 5 minutes'), findsNothing);
  });

  testWidgets('countdown decreases each minute before the reminder is due', (
    tester,
  ) async {
    var now = _local(2026, 12, 18, 8);
    repository.onGetReminders = (_, _, _) => Result.success(
      ReminderPage(
        items: [
          sampleReminder(
            id: 'r1',
            name: 'Renewal notice',
            remindAt: _local(2026, 12, 18, 8, 3).toUtc(),
          ),
        ],
      ),
    );

    await _pumpPage(tester, repository: repository, clock: () => now);
    expect(find.text('In 3 minutes'), findsOneWidget);
    expect(repository.listCalls, hasLength(1));

    now = _local(2026, 12, 18, 8, 1);
    await tester.pump(const Duration(minutes: 1));
    await tester.pump();
    expect(find.text('In 2 minutes'), findsOneWidget);
    expect(find.text('In 3 minutes'), findsNothing);
    expect(repository.listCalls, hasLength(1));

    now = _local(2026, 12, 18, 8, 2);
    await tester.pump(const Duration(minutes: 1));
    await tester.pump();
    expect(find.text('In 1 minute'), findsOneWidget);
    expect(find.text('In 2 minutes'), findsNothing);
    expect(repository.listCalls, hasLength(1));
  });

  testWidgets('a reminder crossing its due time refreshes the list', (
    tester,
  ) async {
    var now = _local(2026, 12, 18, 8);
    var refreshed = false;
    repository.onGetReminders = (_, _, _) => Result.success(
      ReminderPage(
        items: [
          if (!refreshed)
            sampleReminder(
              id: 'r1',
              name: 'Renewal notice',
              remindAt: _local(2026, 12, 18, 8, 1).toUtc(),
            ),
        ],
      ),
    );

    await _pumpPage(tester, repository: repository, clock: () => now);
    expect(find.text('Renewal notice'), findsOneWidget);
    expect(repository.listCalls, hasLength(1));

    now = _local(2026, 12, 18, 8, 1);
    refreshed = true;
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();

    expect(repository.listCalls, [
      (ReminderStatus.upcoming, null, null),
      (ReminderStatus.upcoming, null, null),
    ]);
    expect(find.text('Renewal notice'), findsNothing);
    expect(find.text('No upcoming reminders'), findsOneWidget);
  });

  testWidgets('switching to Past loads sent reminders', (tester) async {
    final upcoming = sampleReminder(id: 'u1', name: 'Upcoming item');
    final past = sampleReminder(
      id: 'p1',
      name: 'Past item',
      remindAt: _local(2026, 12, 1).toUtc(),
      sent: true,
    );
    repository.onGetReminders = (status, _, _) => Result.success(
      ReminderPage(items: status == ReminderStatus.past ? [past] : [upcoming]),
    );

    await _pumpPage(tester, repository: repository);
    expect(find.text('Upcoming item'), findsOneWidget);

    await tester.tap(find.text('Past'));
    await tester.pumpAndSettle();

    expect(repository.listCalls, [
      (ReminderStatus.upcoming, null, null),
      (ReminderStatus.past, null, null),
    ]);
    expect(find.text('Past item'), findsOneWidget);
    expect(find.text('Sent'), findsOneWidget);
    expect(find.text('Upcoming item'), findsNothing);
  });

  testWidgets('Past tab refreshes while open so newly sent reminders appear', (
    tester,
  ) async {
    var now = _local(2026, 12, 18, 8);
    var sent = false;
    repository.onGetReminders = (status, _, _) => Result.success(
      ReminderPage(
        items: [
          if (status == ReminderStatus.past && sent)
            sampleReminder(
              id: 'r1',
              name: 'Renewal notice',
              remindAt: _local(2026, 12, 18, 8, 1).toUtc(),
              sent: true,
            ),
        ],
      ),
    );

    await _pumpPage(tester, repository: repository, clock: () => now);
    await tester.tap(find.text('Past'));
    await tester.pumpAndSettle();

    expect(find.text('Renewal notice'), findsNothing);
    expect(find.text('No past reminders'), findsOneWidget);
    expect(repository.listCalls, [
      (ReminderStatus.upcoming, null, null),
      (ReminderStatus.past, null, null),
    ]);

    now = _local(2026, 12, 18, 8, 2);
    sent = true;
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();

    expect(repository.listCalls, [
      (ReminderStatus.upcoming, null, null),
      (ReminderStatus.past, null, null),
      (ReminderStatus.past, null, null),
    ]);
    expect(find.text('Renewal notice'), findsOneWidget);
    expect(find.text('Sent'), findsOneWidget);
    expect(find.text('No past reminders'), findsNothing);
  });

  testWidgets('a failed Past-tab refresh keeps the loaded sent reminders', (
    tester,
  ) async {
    var calls = 0;
    repository.onGetReminders = (status, _, _) {
      calls++;
      if (calls == 3) {
        return const Result.failure(networkRemindersFailure);
      }
      return Result.success(
        ReminderPage(
          items: [
            if (status == ReminderStatus.past)
              sampleReminder(
                id: 'p1',
                name: 'Past item',
                remindAt: _local(2026, 12, 1).toUtc(),
                sent: true,
              ),
          ],
        ),
      );
    };

    await _pumpPage(tester, repository: repository, clock: () => _now);
    await tester.tap(find.text('Past'));
    await tester.pumpAndSettle();
    expect(find.text('Past item'), findsOneWidget);
    expect(find.text('Sent'), findsOneWidget);

    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();

    expect(repository.listCalls, [
      (ReminderStatus.upcoming, null, null),
      (ReminderStatus.past, null, null),
      (ReminderStatus.past, null, null),
    ]);
    expect(find.text('Past item'), findsOneWidget);
    expect(find.text('Sent'), findsOneWidget);
    expect(
      find.text('No connection. Check your internet and try again'),
      findsNothing,
    );
  });

  testWidgets('a foreground reminder_due push refreshes the open Past tab', (
    tester,
  ) async {
    final pushes = StreamController<PushMessageData>.broadcast();
    addTearDown(pushes.close);
    var sent = false;
    repository.onGetReminders = (status, _, _) => Result.success(
      ReminderPage(
        items: [
          if (status == ReminderStatus.past && sent)
            sampleReminder(
              id: 'p1',
              name: 'Past item',
              remindAt: _local(2026, 12, 1).toUtc(),
              sent: true,
            ),
        ],
      ),
    );

    await _pumpPage(
      tester,
      repository: repository,
      clock: () => _now,
      foregroundMessages: pushes.stream,
    );
    await tester.tap(find.text('Past'));
    await tester.pumpAndSettle();
    expect(find.text('No past reminders'), findsOneWidget);

    sent = true;
    pushes.add(
      const PushMessageData(
        data: {'type': 'reminder_due', 'reminder_id': 'p1'},
      ),
    );
    await tester.pumpAndSettle();

    expect(repository.listCalls, [
      (ReminderStatus.upcoming, null, null),
      (ReminderStatus.past, null, null),
      (ReminderStatus.past, null, null),
    ]);
    expect(find.text('Past item'), findsOneWidget);
    expect(find.text('Sent'), findsOneWidget);
  });

  testWidgets('shows the empty state for each tab', (tester) async {
    repository.onGetReminders = (_, _, _) =>
        const Result.success(ReminderPage(items: []));

    await _pumpPage(tester, repository: repository);
    expect(find.text('No upcoming reminders'), findsOneWidget);

    await tester.tap(find.text('Past'));
    await tester.pumpAndSettle();
    expect(find.text('No past reminders'), findsOneWidget);
  });

  testWidgets('a list load failure shows the error and Try again reloads', (
    tester,
  ) async {
    var calls = 0;
    repository.onGetReminders = (_, _, _) {
      calls++;
      return calls == 1
          ? const Result.failure(networkRemindersFailure)
          : Result.success(
              ReminderPage(
                items: [sampleReminder(id: 'r1', name: 'Recovered')],
              ),
            );
    };

    await _pumpPage(tester, repository: repository);

    expect(
      find.text('No connection. Check your internet and try again'),
      findsOneWidget,
    );
    expect(find.text('Recovered'), findsNothing);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(repository.listCalls, hasLength(2));
    expect(
      find.text('No connection. Check your internet and try again'),
      findsNothing,
    );
    expect(find.text('Recovered'), findsOneWidget);
  });

  testWidgets('the linked contract box opens its chat', (tester) async {
    repository.onGetReminders = (_, _, _) => Result.success(
      ReminderPage(
        items: [
          sampleReminder(
            id: 'r1',
            name: 'Renewal',
            chatTitle: 'Rental contract',
          ),
        ],
      ),
    );
    final harness = await _pumpPage(tester, repository: repository);

    await tester.tap(find.text('Rental contract'));
    await tester.pumpAndSettle();

    expect(harness.openedContracts, ['c1']);
  });

  testWidgets('kebab Edit opens the modal prefilled and locked', (
    tester,
  ) async {
    final reminder = sampleReminder(
      id: 'r1',
      name: 'Pay rent',
      remindAt: _local(2026, 12, 23, 8).toUtc(),
    );
    repository
      ..onGetReminders = ((_, _, _) =>
          Result.success(ReminderPage(items: [reminder])))
      ..onGetKeyDates = ((_) => const Result.success([]));
    final harness = await _pumpPage(tester, repository: repository);

    await _tapMenuAction(tester, 'Edit');

    expect(harness.formCubits, hasLength(1));
    expect(harness.formCubits.single.state.isEditing, isTrue);
    expect(harness.formCubits.single.state.name, 'Pay rent');
    expect(find.text('Edit reminder'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('contract-locked-field')),
        matching: find.text('Rental contract'),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('contract-dropdown')), findsNothing);
    expect(find.byKey(const Key('contract-locked-field')), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Edit reminder'), findsNothing);
  });

  testWidgets('delete asks first: Cancel keeps it, Delete removes it', (
    tester,
  ) async {
    final reminder = sampleReminder(id: 'r1', name: 'Renewal notice');
    repository.onGetReminders = (_, _, _) =>
        Result.success(ReminderPage(items: [reminder]));

    await _pumpPage(tester, repository: repository);

    await _tapMenuAction(tester, 'Delete');
    expect(find.text('Delete reminder?'), findsOneWidget);
    expect(
      find.text('This reminder will be deleted. This cannot be undone.'),
      findsOneWidget,
    );
    expect(repository.deleteCalls, isEmpty);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Delete reminder?'), findsNothing);
    expect(repository.deleteCalls, isEmpty);
    expect(find.text('Renewal notice'), findsOneWidget);

    await _tapMenuAction(tester, 'Delete');
    await tester.tap(find.byKey(const Key('delete-confirm')));
    await tester.pumpAndSettle();

    expect(repository.deleteCalls, ['r1']);
    expect(find.text('Renewal notice'), findsNothing);
    expect(find.text('No upcoming reminders'), findsOneWidget);
  });

  testWidgets('a delete failure keeps the card and shows the error', (
    tester,
  ) async {
    repository
      ..onGetReminders = ((_, _, _) => Result.success(
        ReminderPage(
          items: [sampleReminder(id: 'r1', name: 'Keep me')],
        ),
      ))
      ..onDeleteReminder = ((_) =>
          const Result.failure(networkRemindersFailure));

    await _pumpPage(tester, repository: repository);
    await _tapMenuAction(tester, 'Delete');
    await tester.tap(find.byKey(const Key('delete-confirm')));
    await tester.pumpAndSettle();

    expect(repository.deleteCalls, ['r1']);
    expect(find.text('Keep me'), findsOneWidget);
    expect(
      find.text('No connection. Check your internet and try again'),
      findsOneWidget,
    );
  });

  testWidgets(
    'floating Create opens the modal and a successful create refreshes',
    (tester) async {
      final items = [
        sampleReminder(
          id: 'r1',
          name: 'Existing',
          remindAt: _local(2026, 12, 23, 8).toUtc(),
        ),
      ];
      repository
        ..onGetReminders = ((_, _, _) =>
            Result.success(ReminderPage(items: List.of(items))))
        ..onGetContracts = (() => const Result.success([_rental]))
        ..onGetKeyDates = ((_) => const Result.success([]))
        ..onCreateReminder = ((name, chatId, remindAt) {
          final created = sampleReminder(
            id: 'new',
            name: name,
            chatId: chatId,
            remindAt: remindAt,
          );
          items.add(created);
          return Result.success(created);
        });
      final harness = await _pumpPage(tester, repository: repository);

      await tester.tap(find.byKey(const Key('create-reminder-fab')));
      await tester.pumpAndSettle();
      expect(find.text('New reminder'), findsOneWidget);

      await tester.enterText(_formNameField(), 'New deadline');
      await tester.pump();
      await tester.tap(find.byKey(const Key('contract-dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rental contract').last);
      await tester.pumpAndSettle();
      await _submitForm(tester);

      expect(repository.createCalls, [
        ('New deadline', 'c1', _local(2026, 12, 18, 9).toUtc()),
      ]);
      expect(find.text('New reminder'), findsNothing);
      expect(repository.listCalls, [
        (ReminderStatus.upcoming, null, null),
        (ReminderStatus.upcoming, null, null),
      ]);
      expect(harness.formCubits, hasLength(1));
      expect(harness.formCubits.single.state.submitted, isTrue);
      expect(find.text('New deadline'), findsOneWidget);
    },
  );

  testWidgets('editing a reminder refreshes the list after Save', (
    tester,
  ) async {
    var item = sampleReminder(
      id: 'r1',
      name: 'Old name',
      remindAt: _local(2026, 12, 23, 8).toUtc(),
    );
    repository
      ..onGetReminders = ((_, _, _) =>
          Result.success(ReminderPage(items: [item])))
      ..onGetKeyDates = ((_) => const Result.success([]))
      ..onUpdateReminder = ((reminderId, update) {
        final updated = Reminder(
          reminderId: reminderId,
          name: update.name ?? item.name,
          chatId: item.chatId,
          chatTitle: item.chatTitle,
          remindAt: update.remindAt ?? item.remindAt,
          sent: item.sent,
          createdAt: item.createdAt,
        );
        item = updated;
        return Result.success(updated);
      });
    final harness = await _pumpPage(tester, repository: repository);

    await _tapMenuAction(tester, 'Edit');
    await tester.enterText(_formNameField(), 'New name');
    await tester.pump();
    await _submitForm(tester);

    expect(repository.updateCalls, [
      ('r1', const ReminderUpdate(name: 'New name')),
    ]);
    expect(repository.listCalls, hasLength(2));
    expect(harness.formCubits.single.state.submitted, isTrue);
    expect(find.text('New name'), findsOneWidget);
    expect(find.text('Old name'), findsNothing);
  });

  testWidgets('scrolling to the end loads the next page', (tester) async {
    final firstPage = List.generate(
      6,
      (index) => sampleReminder(
        id: 'r${index + 1}',
        name: 'Reminder ${index + 1}',
        remindAt: _local(2026, 12, 23, 8).toUtc(),
      ),
    );
    final secondPage = [
      sampleReminder(
        id: 'r7',
        name: 'Reminder 7',
        remindAt: _local(2026, 12, 24, 8).toUtc(),
      ),
    ];
    repository.onGetReminders = (status, cursor, _) => Result.success(
      cursor == null
          ? ReminderPage(items: firstPage, nextCursor: 'cursor-2')
          : ReminderPage(items: secondPage),
    );
    final harness = await _pumpPage(tester, repository: repository);

    await tester.drag(find.byType(ListView), const Offset(0, -1500));
    await tester.pumpAndSettle();

    expect(repository.listCalls, [
      (ReminderStatus.upcoming, null, null),
      (ReminderStatus.upcoming, 'cursor-2', null),
    ]);
    final state = harness.cubit.state as RemindersLoaded;
    expect(state.items.map((item) => item.reminderId), [
      'r1',
      'r2',
      'r3',
      'r4',
      'r5',
      'r6',
      'r7',
    ]);
    expect(state.nextCursor, isNull);
    expect(state.loadingMore, isFalse);
  });

  testWidgets('a next-page failure shows a footer retry that reloads it', (
    tester,
  ) async {
    final firstPage = List.generate(
      6,
      (index) => sampleReminder(
        id: 'r${index + 1}',
        name: 'Reminder ${index + 1}',
        remindAt: _local(2026, 12, 23, 8).toUtc(),
      ),
    );
    var secondCalls = 0;
    repository.onGetReminders = (status, cursor, _) {
      if (cursor == null) {
        return Result.success(
          ReminderPage(items: firstPage, nextCursor: 'cursor-2'),
        );
      }
      secondCalls++;
      if (secondCalls == 1) {
        return const Result.failure(networkRemindersFailure);
      }
      return Result.success(
        ReminderPage(
          items: [
            sampleReminder(
              id: 'r7',
              name: 'Reminder 7',
              remindAt: _local(2026, 12, 24, 8).toUtc(),
            ),
          ],
        ),
      );
    };
    final harness = await _pumpPage(tester, repository: repository);

    await tester.drag(find.byType(ListView), const Offset(0, -1500));
    await tester.pumpAndSettle();

    expect(
      find.text('No connection. Check your internet and try again'),
      findsOneWidget,
    );
    final failed = harness.cubit.state as RemindersLoaded;
    expect(failed.loadMoreError, isNotNull);
    expect(failed.items, hasLength(6));

    await tester.ensureVisible(find.text('Try again'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(secondCalls, 2);
    final loaded = harness.cubit.state as RemindersLoaded;
    expect(loaded.loadMoreError, isNull);
    expect(loaded.items.last.reminderId, 'r7');
  });

  testWidgets('renders in Arabic RTL dark mode', (tester) async {
    repository.onGetReminders = (_, _, _) => Result.success(
      ReminderPage(
        items: [
          sampleReminder(
            id: 'r1',
            name: 'تجديد الإيجار',
            remindAt: _local(2026, 12, 23, 8).toUtc(),
          ),
        ],
      ),
    );

    await _pumpPage(
      tester,
      repository: repository,
      language: 'ar',
      brightness: Brightness.dark,
    );

    expect(find.text('القادمة'), findsOneWidget);
    expect(find.text('السابقة'), findsOneWidget);
    expect(find.text('تجديد الإيجار'), findsOneWidget);
    expect(find.text('خلال 5 أيام'), findsOneWidget);
    expect(find.text('العقد المرتبط'), findsOneWidget);
    expect(find.text('إنشاء تذكير'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(RemindersPage))),
      TextDirection.rtl,
    );
    expect(tester.takeException(), isNull);
  });
}
