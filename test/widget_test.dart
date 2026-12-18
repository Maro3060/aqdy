import 'package:aqdy/app.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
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
}
