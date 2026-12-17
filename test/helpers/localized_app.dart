import 'package:aqdy/core/l10n/l10n.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// MaterialApp wired like App: LocaleCubit, shared strings and EN/AR.
Widget localizedApp({required LocaleCubit localeCubit, required Widget home}) {
  return BlocProvider.value(
    value: localeCubit,
    child: BlocBuilder<LocaleCubit, Locale>(
      builder: (context, locale) => MaterialApp(
        locale: locale,
        supportedLocales: LocaleCubit.supportedLocales,
        localizationsDelegates: [
          ...featureL10nDelegates,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: home,
      ),
    ),
  );
}
