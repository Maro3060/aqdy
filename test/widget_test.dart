import 'package:aqdy/app.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/core/theme/app_theme.dart';
import 'package:aqdy/shared/widgets/app_header.dart';
import 'package:aqdy/shared/widgets/app_shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/memory_preferences_store.dart';

void main() {
  testWidgets('App starts on the initial route inside the app shell', (
    tester,
  ) async {
    await tester.pumpWidget(
      App(localeCubit: LocaleCubit(MemoryPreferencesStore())),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppShell), findsOneWidget);
    expect(find.byType(AppHeader), findsOneWidget);

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(find.byType(Drawer), findsOneWidget);
  });

  testWidgets('App follows the LocaleCubit language', (tester) async {
    final localeCubit = LocaleCubit(MemoryPreferencesStore());
    await tester.pumpWidget(App(localeCubit: localeCubit));

    BuildContext context() => tester.element(find.byType(Scaffold).first);
    expect(Localizations.localeOf(context()), const Locale('en'));

    await localeCubit.toggle();
    await tester.pumpAndSettle();

    expect(Localizations.localeOf(context()), const Locale('ar'));
    expect(Directionality.of(context()), TextDirection.rtl);
  });

  testWidgets('App configures both themes and follows the system mode', (
    tester,
  ) async {
    await tester.pumpWidget(
      App(localeCubit: LocaleCubit(MemoryPreferencesStore())),
    );
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.theme, AppTheme.light);
    expect(app.darkTheme, AppTheme.dark);
    expect(app.themeMode, ThemeMode.system);
  });

  testWidgets('App follows the platform light and dark brightness', (
    tester,
  ) async {
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;

    await tester.pumpWidget(
      App(localeCubit: LocaleCubit(MemoryPreferencesStore())),
    );
    await tester.pumpAndSettle();

    BuildContext context() => tester.element(find.byType(Scaffold).first);
    expect(Theme.of(context()).brightness, Brightness.light);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();

    expect(Theme.of(context()).brightness, Brightness.dark);
  });
}
