import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/localized_app.dart';
import '../../../helpers/memory_preferences_store.dart';

/// Pumps [page] in the app's localized MaterialApp, in [language].
Future<void> pumpPage(
  WidgetTester tester,
  Widget page, {
  String language = 'en',
}) async {
  final localeCubit = LocaleCubit(
    MemoryPreferencesStore(),
    fallback: Locale(language),
  );
  addTearDown(localeCubit.close);
  await tester.pumpWidget(localizedApp(localeCubit: localeCubit, home: page));
  await tester.pumpAndSettle();
}

/// Scrolls [finder] into view, then taps it.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// The text field whose placeholder is [hint].
Finder fieldWithHint(String hint) => find.widgetWithText(TextField, hint);
