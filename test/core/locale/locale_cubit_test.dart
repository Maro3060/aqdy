import 'dart:ui' show Locale;

import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/memory_preferences_store.dart';

void main() {
  late MemoryPreferencesStore prefs;

  setUp(() => prefs = MemoryPreferencesStore());

  test('supports English and Arabic', () {
    expect(LocaleCubit.supportedLocales, const [Locale('en'), Locale('ar')]);
  });

  test('starts with the fallback locale', () {
    final cubit = LocaleCubit(prefs, fallback: const Locale('ar'));

    expect(cubit.state, const Locale('ar'));
  });

  test('load restores the saved locale', () async {
    prefs.values[LocaleCubit.storageKey] = 'ar';
    final cubit = LocaleCubit(prefs);

    await cubit.load();

    expect(cubit.state, const Locale('ar'));
  });

  test('load keeps the fallback when the saved value is unsupported', () async {
    prefs.values[LocaleCubit.storageKey] = 'fr';
    final cubit = LocaleCubit(prefs);

    await cubit.load();

    expect(cubit.state, const Locale('en'));
  });

  test('toggle switches English to Arabic and saves it', () async {
    final cubit = LocaleCubit(prefs);

    await cubit.toggle();

    expect(cubit.state, const Locale('ar'));
    expect(prefs.values[LocaleCubit.storageKey], 'ar');
  });

  test('setLocale switches to a supported locale and saves it', () async {
    final cubit = LocaleCubit(prefs);
    addTearDown(cubit.close);

    await cubit.setLocale(const Locale('ar'));

    expect(cubit.state, const Locale('ar'));
    expect(prefs.values[LocaleCubit.storageKey], 'ar');

    await cubit.setLocale(const Locale('en'));

    expect(cubit.state, const Locale('en'));
    expect(prefs.values[LocaleCubit.storageKey], 'en');
  });

  test('setLocale ignores unsupported locales', () async {
    final cubit = LocaleCubit(prefs);
    addTearDown(cubit.close);

    await cubit.setLocale(const Locale('fr'));

    expect(cubit.state, const Locale('en'));
    expect(prefs.values[LocaleCubit.storageKey], isNull);
  });

  test('toggle switches Arabic back to English', () async {
    final cubit = LocaleCubit(prefs, fallback: const Locale('ar'));

    await cubit.toggle();

    expect(cubit.state, const Locale('en'));
    expect(prefs.values[LocaleCubit.storageKey], 'en');
  });
}
