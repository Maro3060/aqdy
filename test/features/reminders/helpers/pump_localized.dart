import 'package:aqdy/core/l10n/l10n.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/core/theme/app_theme.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/memory_preferences_store.dart';

/// Pumps [home] in the app's localized MaterialApp, in [language] and
/// [brightness].
Future<void> pumpLocalizedApp(
  WidgetTester tester,
  Widget home, {
  String language = 'en',
  Brightness brightness = Brightness.light,
}) async {
  final localeCubit = LocaleCubit(
    MemoryPreferencesStore(),
    fallback: Locale(language),
  );
  addTearDown(localeCubit.close);
  await tester.pumpWidget(
    BlocProvider.value(
      value: localeCubit,
      child: BlocBuilder<LocaleCubit, Locale>(
        builder: (context, locale) => MaterialApp(
          locale: locale,
          supportedLocales: LocaleCubit.supportedLocales,
          localizationsDelegates: [
            ...featureL10nDelegates,
            ...GlobalMaterialLocalizations.delegates,
          ],
          theme: AppTheme.light(locale),
          darkTheme: AppTheme.dark(locale),
          themeMode: brightness == Brightness.dark
              ? ThemeMode.dark
              : ThemeMode.light,
          home: home,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
