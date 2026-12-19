import 'package:aqdy/core/theme/theme_mode_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/memory_preferences_store.dart';

void main() {
  late MemoryPreferencesStore prefs;

  setUp(() => prefs = MemoryPreferencesStore());

  test('starts on system', () {
    final cubit = ThemeModeCubit(prefs);
    addTearDown(cubit.close);

    expect(cubit.state, ThemeMode.system);
  });

  test('starts with a custom fallback', () {
    final cubit = ThemeModeCubit(prefs, fallback: ThemeMode.dark);
    addTearDown(cubit.close);

    expect(cubit.state, ThemeMode.dark);
  });

  test('load restores the saved mode', () async {
    prefs.values[ThemeModeCubit.storageKey] = 'dark';
    final cubit = ThemeModeCubit(prefs);
    addTearDown(cubit.close);

    await cubit.load();

    expect(cubit.state, ThemeMode.dark);
  });

  test('load keeps the current mode for an unsupported saved value', () async {
    prefs.values[ThemeModeCubit.storageKey] = 'sepia';
    final cubit = ThemeModeCubit(prefs, fallback: ThemeMode.light);
    addTearDown(cubit.close);

    await cubit.load();

    expect(cubit.state, ThemeMode.light);
  });

  test('setMode emits and saves the choice', () async {
    final cubit = ThemeModeCubit(prefs);
    addTearDown(cubit.close);

    await cubit.setMode(ThemeMode.light);
    expect(cubit.state, ThemeMode.light);
    expect(prefs.values[ThemeModeCubit.storageKey], 'light');

    await cubit.setMode(ThemeMode.dark);
    expect(cubit.state, ThemeMode.dark);
    expect(prefs.values[ThemeModeCubit.storageKey], 'dark');

    await cubit.setMode(ThemeMode.system);
    expect(cubit.state, ThemeMode.system);
    expect(prefs.values[ThemeModeCubit.storageKey], 'system');
  });
}
