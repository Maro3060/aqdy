import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/core/theme/app_theme.dart';
import 'package:aqdy/features/auth/presentation/widgets/auth_form_layout.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/localized_app.dart';
import '../../../helpers/memory_preferences_store.dart';

/// Pumps [page] in the app's localized MaterialApp, in [language], under the
/// app's light theme.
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
  await tester.pumpWidget(
    localizedApp(
      localeCubit: localeCubit,
      home: Theme(data: AppTheme.light(localeCubit.state), child: page),
    ),
  );
  await tester.pumpAndSettle();
}

/// Scrolls [finder] into view, then taps it.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// The text field under the label [label].
Finder fieldWithLabel(String label) => find.descendant(
  of: find.widgetWithText(LabeledField, label),
  matching: find.byType(TextField),
);

/// The color [text] is drawn in.
Color? textColor(WidgetTester tester, String text) => tester
    .widget<RichText>(
      find.descendant(of: find.text(text), matching: find.byType(RichText)),
    )
    .text
    .style
    ?.color;
