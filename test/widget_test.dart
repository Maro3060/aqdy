// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:aqdy/app.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/memory_preferences_store.dart';

void main() {
  testWidgets('Counter increments smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(
      App(localeCubit: LocaleCubit(MemoryPreferencesStore())),
    );

    // Verify that our counter starts at 0.
    expect(find.text('0'), findsOneWidget);
    expect(find.text('1'), findsNothing);

    // Tap the '+' icon and trigger a frame.
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();

    // Verify that our counter has incremented.
    expect(find.text('0'), findsNothing);
    expect(find.text('1'), findsOneWidget);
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
