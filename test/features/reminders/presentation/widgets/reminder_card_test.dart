import 'package:aqdy/features/reminders/domain/entities/reminder.dart';
import 'package:aqdy/features/reminders/presentation/widgets/reminder_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_localized.dart';

final _now = DateTime(2026, 12, 18, 9);

Reminder _reminder({
  String name = 'Renewal notice',
  String? chatTitle = 'Rental contract',
  DateTime? remindAt,
  bool sent = false,
}) => Reminder(
  reminderId: 'r1',
  name: name,
  chatId: 'c1',
  chatTitle: chatTitle,
  remindAt: remindAt ?? DateTime(2026, 12, 23, 9).toUtc(),
  sent: sent,
  createdAt: DateTime(2026, 12, 1, 9),
);

Future<void> _pumpCard(
  WidgetTester tester,
  Reminder reminder, {
  String language = 'en',
  Brightness brightness = Brightness.light,
  ValueChanged<String>? onOpenContract,
  VoidCallback? onEdit,
  VoidCallback? onDelete,
}) async {
  await pumpLocalizedApp(
    tester,
    Scaffold(
      body: Center(
        child: SizedBox(
          width: 360,
          child: ReminderCard(
            reminder: reminder,
            now: _now,
            onOpenContract: onOpenContract ?? (_) {},
            onEdit: onEdit ?? () {},
            onDelete: onDelete ?? () {},
          ),
        ),
      ),
    ),
    language: language,
    brightness: brightness,
  );
}

void main() {
  testWidgets('shows the name, linked contract and local date-time', (
    tester,
  ) async {
    final reminder = _reminder();

    await _pumpCard(tester, reminder);

    expect(find.text('Renewal notice'), findsOneWidget);
    expect(find.text('Linked contract'), findsOneWidget);
    expect(find.text('Rental contract'), findsOneWidget);
    expect(find.text('In 5 days'), findsOneWidget);
    final dateText = DateFormat.yMMMd('en')
        .add_jm()
        .format(reminder.remindAt.toLocal());
    expect(find.text(dateText), findsOneWidget);
  });

  testWidgets('shows the Sent and Due now pills', (tester) async {
    await _pumpCard(
      tester,
      _reminder(sent: true, remindAt: DateTime(2026, 12, 1, 9).toUtc()),
    );
    expect(find.text('Sent'), findsOneWidget);

    await _pumpCard(
      tester,
      _reminder(remindAt: DateTime(2026, 12, 18, 8).toUtc()),
    );
    expect(find.text('Due now'), findsOneWidget);
  });

  testWidgets('shows hours and minutes when less than a day remains', (
    tester,
  ) async {
    await _pumpCard(
      tester,
      _reminder(remindAt: DateTime(2026, 12, 18, 20).toUtc()),
    );
    expect(find.text('In 11 hours'), findsOneWidget);

    await _pumpCard(
      tester,
      _reminder(remindAt: DateTime(2026, 12, 18, 9, 30).toUtc()),
    );
    expect(find.text('In 30 minutes'), findsOneWidget);

    await _pumpCard(
      tester,
      _reminder(remindAt: DateTime(2026, 12, 18, 9, 0, 30).toUtc()),
    );
    expect(find.text('In 1 minute'), findsOneWidget);
  });

  testWidgets('shows Arabic hours and minutes when less than a day remains', (
    tester,
  ) async {
    await _pumpCard(
      tester,
      _reminder(remindAt: DateTime(2026, 12, 18, 20).toUtc()),
      language: 'ar',
      brightness: Brightness.dark,
    );
    expect(find.text('خلال 11 ساعة'), findsOneWidget);

    await _pumpCard(
      tester,
      _reminder(remindAt: DateTime(2026, 12, 18, 9, 30).toUtc()),
      language: 'ar',
      brightness: Brightness.dark,
    );
    expect(find.text('خلال 30 دقيقة'), findsOneWidget);
  });

  testWidgets(
    'falls back to Untitled contract when the title is null or empty',
    (tester) async {
      for (final title in <String?>[null, '', '   ']) {
        await _pumpCard(tester, _reminder(chatTitle: title));

        expect(find.text('Untitled contract'), findsOneWidget);
        expect(find.text('Linked contract'), findsOneWidget);
      }
    },
  );

  testWidgets('linked contract box opens the chat', (tester) async {
    final opened = <String>[];

    await _pumpCard(tester, _reminder(), onOpenContract: opened.add);
    await tester.tap(find.text('Rental contract'));
    await tester.pumpAndSettle();

    expect(opened, ['c1']);
  });

  testWidgets('kebab menu calls edit and delete', (tester) async {
    var edits = 0;
    var deletes = 0;

    await _pumpCard(
      tester,
      _reminder(),
      onEdit: () => edits++,
      onDelete: () => deletes++,
    );

    await tester.tap(find.byTooltip('More options'));
    await tester.pumpAndSettle();
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(edits, 1);

    await tester.tap(find.byTooltip('More options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(deletes, 1);
  });

  testWidgets('renders in Arabic dark mode', (tester) async {
    await _pumpCard(
      tester,
      _reminder(),
      language: 'ar',
      brightness: Brightness.dark,
    );

    expect(find.text('العقد المرتبط'), findsOneWidget);
    expect(find.text('خلال 5 أيام'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(ReminderCard))),
      TextDirection.rtl,
    );
    expect(tester.takeException(), isNull);
  });
}
