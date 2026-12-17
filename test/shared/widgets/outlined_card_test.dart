import 'package:aqdy/shared/widgets/outlined_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap({
  String title = 'PDF Export Ready',
  String message =
      'Your read-only PDF has been generated with verified digital sign-seals.',
  String? timestamp = '12 mins ago',
  String? actionLabel = 'Download PDF',
  VoidCallback? onActionTap,
  bool actionEnabled = true,
  VoidCallback? onTap,
  IconData? icon,
  TextDirection direction = TextDirection.ltr,
}) {
  return MaterialApp(
    home: Directionality(
      textDirection: direction,
      child: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: OutlinedCard(
            title: title,
            message: message,
            timestamp: timestamp,
            actionLabel: actionLabel,
            onActionTap: actionEnabled ? (onActionTap ?? () {}) : null,
            onTap: onTap,
            icon: icon,
          ),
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
    await tester.pumpWidget(_wrap(timestamp: null, actionLabel: null));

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

    await tester.pumpWidget(_wrap(direction: TextDirection.rtl));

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
}
