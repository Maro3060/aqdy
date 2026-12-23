import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/shared/widgets/outlined_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/localized_app.dart';
import '../../helpers/memory_preferences_store.dart';

DateTime _ago(Duration duration) => DateTime.now().subtract(duration);

Widget _wrap({
  String title = 'PDF Export Ready',
  String message =
      'Your read-only PDF has been generated with verified digital sign-seals.',
  DateTime? timestamp,
  bool showTimestamp = true,
  String? actionLabel = 'Download PDF',
  VoidCallback? onActionTap,
  bool actionEnabled = true,
  VoidCallback? onTap,
  IconData? icon,
  Locale locale = const Locale('en'),
}) {
  return localizedApp(
    localeCubit: LocaleCubit(MemoryPreferencesStore(), fallback: locale),
    home: Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: OutlinedCard(
          title: title,
          message: message,
          timestamp: showTimestamp
              ? (timestamp ?? _ago(const Duration(minutes: 12)))
              : null,
          actionLabel: actionLabel,
          onActionTap: actionEnabled ? (onActionTap ?? () {}) : null,
          onTap: onTap,
          icon: icon,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('renders title, timestamp, message and action', (tester) async {
    await tester.pumpWidget(_wrap());

    expect(find.text('PDF Export Ready'), findsOneWidget);
    expect(find.text('12 mins ago'), findsOneWidget);
    expect(
      find.text(
        'Your read-only PDF has been generated with verified digital sign-seals.',
      ),
      findsOneWidget,
    );
    expect(find.text('Download PDF'), findsOneWidget);
  });

  testWidgets('hides the timestamp and action when they are null', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(showTimestamp: false, actionLabel: null));

    expect(find.byType(FilledButton), findsNothing);
    expect(find.text('12 mins ago'), findsNothing);
    expect(find.text('PDF Export Ready'), findsOneWidget);
  });

  testWidgets('the action reports taps', (tester) async {
    var actions = 0;
    await tester.pumpWidget(_wrap(onActionTap: () => actions++));

    await tester.tap(find.text('Download PDF'));
    await tester.pump();

    expect(actions, 1);
  });

  testWidgets('tapping the card reports taps, tapping the action does not', (
    tester,
  ) async {
    var cardTaps = 0;
    var actions = 0;
    await tester.pumpWidget(
      _wrap(onTap: () => cardTaps++, onActionTap: () => actions++),
    );

    await tester.tap(find.text('PDF Export Ready'));
    await tester.pump();
    expect(cardTaps, 1);

    await tester.tap(find.text('Download PDF'));
    await tester.pump();
    expect(actions, 1);
    expect(cardTaps, 1, reason: 'the action must not bubble to the card');
  });

  testWidgets('shows the optional icon beside the title', (tester) async {
    await tester.pumpWidget(_wrap(icon: Icons.picture_as_pdf_outlined));

    expect(find.byIcon(Icons.picture_as_pdf_outlined), findsOneWidget);
  });

  testWidgets('is rounded and outlined by theme colors', (tester) async {
    await tester.pumpWidget(_wrap());

    final material = tester.widget<Material>(
      find
          .descendant(
            of: find.byType(OutlinedCard),
            matching: find.byType(Material),
          )
          .first,
    );
    final shape = material.shape! as RoundedRectangleBorder;
    expect(shape.borderRadius, BorderRadius.circular(16));
    expect(shape.side.width, 1.0);
  });

  testWidgets('lays out in RTL on a narrow screen without overflowing', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320 * 3, 400 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(locale: const Locale('ar')));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('PDF Export Ready'), findsOneWidget);
  });
  testWidgets('a null onActionTap makes the action look disabled', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(actionEnabled: false));

    final colors = Theme.of(tester.element(find.byType(OutlinedCard)))
        .colorScheme;
    final fill = tester.widget<Material>(
      find.descendant(
        of: find.byType(FilledButton),
        matching: find.byType(Material),
      ),
    );
    final label = tester.widget<DefaultTextStyle>(
      find
          .ancestor(
            of: find.text('Download PDF'),
            matching: find.byType(DefaultTextStyle),
          )
          .first,
    );

    expect(fill.color, colors.onSurface.withValues(alpha: 0.12));
    expect(label.style.color, colors.onSurface.withValues(alpha: 0.38));
  });

  group('timestamp is shown as relative time', () {
    Future<void> expectShown(
      WidgetTester tester,
      DateTime time,
      String text, {
      Locale locale = const Locale('en'),
    }) async {
      await tester.pumpWidget(_wrap(timestamp: time, locale: locale));
      await tester.pumpAndSettle();
      expect(find.text(text), findsOneWidget);
    }

    testWidgets('under a minute', (tester) async {
      await expectShown(tester, _ago(const Duration(seconds: 30)), 'Just now');
    });

    testWidgets('in minutes', (tester) async {
      await expectShown(tester, _ago(const Duration(minutes: 1)), '1 min ago');
      await expectShown(
        tester,
        _ago(const Duration(minutes: 12)),
        '12 mins ago',
      );
    });

    testWidgets('in hours', (tester) async {
      await expectShown(
        tester,
        _ago(const Duration(hours: 3, minutes: 5)),
        '3 hours ago',
      );
    });

    testWidgets('in days, up to 6', (tester) async {
      await expectShown(tester, _ago(const Duration(days: 2)), '2 days ago');
    });

    testWidgets('as a date after a week', (tester) async {
      final time = _ago(const Duration(days: 10));
      await expectShown(tester, time, DateFormat.yMMMd('en').format(time));
    });

    testWidgets('in Arabic', (tester) async {
      await expectShown(
        tester,
        _ago(const Duration(minutes: 2)),
        'قبل دقيقتين',
        locale: const Locale('ar'),
      );
      await expectShown(
        tester,
        _ago(const Duration(hours: 5)),
        'قبل 5 ساعات',
        locale: const Locale('ar'),
      );
    });
  });
}
