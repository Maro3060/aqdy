import 'dart:ui' show Locale;

import 'package:aqdy/core/services/storage/preferences_store.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// App-wide language (English or Arabic), saved between launches.
///
/// Provided above MaterialApp in app.dart and loaded in bootstrap.dart, so
/// any widget can read it with `context.watch<LocaleCubit>()` and switch it
/// with `context.read<LocaleCubit>().toggle()`.
class LocaleCubit extends Cubit<Locale> {
  LocaleCubit(this._preferences, {Locale fallback = const Locale('en')})
    : super(fallback);

  static const supportedLocales = [Locale('en'), Locale('ar')];
  static const storageKey = 'app_locale';

  final PreferencesStore _preferences;

  /// Restores the saved language; keeps the current one if none is saved.
  Future<void> load() async {
    final saved = await _preferences.getString(storageKey);
    for (final locale in supportedLocales) {
      if (locale.languageCode == saved) emit(locale);
    }
  }

  /// Switches between English and Arabic and saves the choice.
  Future<void> toggle() => setLocale(
    state.languageCode == 'ar' ? const Locale('en') : const Locale('ar'),
  );

  /// Switches to a supported locale and saves the choice.
  Future<void> setLocale(Locale locale) async {
    if (!supportedLocales.contains(locale)) return;
    emit(locale);
    await _preferences.setString(storageKey, locale.languageCode);
  }
}
