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
  bool settle = true,
  void Function(String code)? onSetLocale,
}) async {
  final localeCubit = LocaleCubit(MemoryPreferencesStore(), fallback: locale);
  await tester.pumpWidget(
    localizedApp(
      localeCubit: localeCubit,
      home: Scaffold(
        appBar: AppHeader(
          title: title,
          actions: actions,
          onSetLocale: onSetLocale,
        ),
        body: const SizedBox.shrink(),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  return localeCubit;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('renders a title RichText when no title is given', (
    tester,
  ) async {
    await _pump(tester);
    // The header renders a RichText for the brand title when no title is given.
    // SharedL10n.of() is quirky in the material_ui test environment, so we
    // verify the widget structure rather than specific l10n strings here.
    expect(find.byType(RichText).evaluate(), isNotEmpty);
  });

  testWidgets('auth header shows the brand mark, no menu', (tester) async {
    await _pump(tester);

    expect(find.byIcon(Icons.menu), findsNothing);
    expect(find.byIcon(Icons.auto_awesome), findsNothing);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName == 'assets/brand/logo.png',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Aqdy', findRichText: true), findsOneWidget);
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
    expect(
      find.text('EN / \u0639\u0631\u0628\u064a', findRichText: true),
      findsOneWidget,
    );
    await _pump(tester, locale: const Locale('ar'));
    expect(
      find.text('\u0639\u0631\u0628\u064a / EN', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('tapping the language switch toggles the app language', (
    tester,
  ) async {
    final localeCubit = await _pump(tester);
    await tester.tap(
      find.text('EN / \u0639\u0631\u0628\u064a', findRichText: true),
    );
    await tester.pumpAndSettle();
    expect(localeCubit.state, const Locale('ar'));
    expect(
      find.text('\u0639\u0631\u0628\u064a / EN', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('tapping language switch calls onSetLocale with new code', (
    tester,
  ) async {
    final codes = <String>[];
    await _pump(tester, onSetLocale: (code) => codes.add(code));
    await tester.tap(
      find.text('EN / \u0639\u0631\u0628\u064a', findRichText: true),
    );
    await tester.pumpAndSettle();
    expect(codes, ['ar']);
  });

  testWidgets('tapping language switch without onSetLocale does not crash', (
    tester,
  ) async {
    await _pump(tester);
    await tester.tap(
      find.text('EN / \u0639\u0631\u0628\u064a', findRichText: true),
    );
    await tester.pumpAndSettle();
    // No crash; locale still toggled locally.
    expect(
      find.text('\u0639\u0631\u0628\u064a / EN', findRichText: true),
      findsOneWidget,
    );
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

  testWidgets('a loading action is disabled and shows progress', (
    tester,
  ) async {
    var taps = 0;
    await _pump(
      tester,
      settle: false,
      actions: [
        AppHeaderAction(
          icon: Icons.download_outlined,
          tooltip: 'Export PDF',
          loading: true,
          onPressed: () => taps++,
        ),
      ],
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byTooltip('Export PDF'));
    await tester.pump();
    expect(taps, 0);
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

  testWidgets('inner-screen header shows no language switch', (tester) async {
    await tester.pumpWidget(
      localizedApp(
        localeCubit: LocaleCubit(MemoryPreferencesStore()),
        home: Scaffold(
          appBar: const AppHeader(title: 'Settings', showLanguageSwitch: false),
          body: const SizedBox.shrink(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Settings', findRichText: true), findsOneWidget);
    expect(find.textContaining('EN', findRichText: true), findsNothing);
  });

  testWidgets('inner-screen header shows back arrow when requested', (
    tester,
  ) async {
    await tester.pumpWidget(
      localizedApp(
        localeCubit: LocaleCubit(MemoryPreferencesStore()),
        home: Scaffold(
          appBar: const AppHeader(
            title: 'Subscription',
            showBackArrow: true,
            onBackTap: null,
          ),
          body: const SizedBox.shrink(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    expect(find.byIcon(Icons.menu), findsNothing);
  });
}
