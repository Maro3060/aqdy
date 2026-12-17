import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/shared/widgets/app_header.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/localized_app.dart';
import '../../helpers/memory_preferences_store.dart';

Future<LocaleCubit> _pump(
  WidgetTester tester, {
  String? title,
  List<Widget> actions = const [],
  Locale locale = const Locale('en'),
}) async {
  final localeCubit = LocaleCubit(MemoryPreferencesStore(), fallback: locale);
  await tester.pumpWidget(
    localizedApp(
      localeCubit: localeCubit,
      home: Scaffold(
        appBar: AppHeader(title: title, actions: actions),
        body: const SizedBox.shrink(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return localeCubit;
}

void main() {
  testWidgets('shows "Aqdy AI" when no title is given', (tester) async {
    await _pump(tester);

    expect(find.text('Aqdy AI', findRichText: true), findsOneWidget);
  });

  testWidgets('shows a given title without the badge', (tester) async {
    await _pump(tester, title: 'History');

    expect(find.text('History', findRichText: true), findsOneWidget);
    expect(find.textContaining('AI', findRichText: true), findsNothing);
  });

  testWidgets('the language switch shows the current language first', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text('EN / عربي', findRichText: true), findsOneWidget);

    await _pump(tester, locale: const Locale('ar'));
    expect(find.text('عربي / EN', findRichText: true), findsOneWidget);
  });

  testWidgets('tapping the language switch toggles the app language', (
    tester,
  ) async {
    final localeCubit = await _pump(tester);

    await tester.tap(find.text('EN / عربي', findRichText: true));
    await tester.pumpAndSettle();

    expect(localeCubit.state, const Locale('ar'));
    expect(find.text('عربي / EN', findRichText: true), findsOneWidget);
  });

  testWidgets('shows the actions a feature passes in', (tester) async {
    var taps = 0;
    await _pump(
      tester,
      actions: [
        AppHeaderAction(
          icon: Icons.help_outline,
          tooltip: 'Help',
          onPressed: () => taps++,
        ),
      ],
    );

    await tester.tap(find.byTooltip('Help'));
    await tester.pump();

    expect(taps, 1);
  });

  testWidgets('works as Scaffold.appBar with a 64 px bar', (tester) async {
    await _pump(tester);

    final header = tester.widget<AppHeader>(find.byType(AppHeader));
    expect(header, isA<PreferredSizeWidget>());
    expect(header.preferredSize.height, 64);
    expect(tester.getSize(find.byType(AppHeader)).height, 64);
  });

  testWidgets('lays out in Arabic on a narrow screen without overflowing', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320 * 3, 640 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await _pump(
      tester,
      locale: const Locale('ar'),
      actions: [AppHeaderAction(icon: Icons.help_outline, onPressed: () {})],
    );

    expect(tester.takeException(), isNull);
    expect(
      Directionality.of(tester.element(find.byType(AppHeader))),
      TextDirection.rtl,
    );
  });
}
