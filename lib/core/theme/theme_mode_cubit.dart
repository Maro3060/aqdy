import 'package:aqdy/core/services/storage/preferences_store.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// App-wide light/dark/system theme preference, saved between launches.
///
/// Provided above MaterialApp in app.dart and loaded in bootstrap.dart, so
/// settings can read and change it with `context.read<ThemeModeCubit>()`.
class ThemeModeCubit extends Cubit<ThemeMode> {
  ThemeModeCubit(
    this._preferences, {
    ThemeMode fallback = ThemeMode.system,
  }) : super(fallback);

  static const storageKey = 'app_theme_mode';

  static const supportedModes = [
    ThemeMode.system,
    ThemeMode.light,
    ThemeMode.dark,
  ];

  final PreferencesStore _preferences;

  /// Restores the saved mode; keeps the current one if none is saved.
  Future<void> load() async {
    final saved = await _preferences.getString(storageKey);
    for (final mode in supportedModes) {
      if (mode.name == saved) emit(mode);
    }
  }

  /// Switches the app theme mode and saves the choice.
  Future<void> setMode(ThemeMode mode) async {
    if (!supportedModes.contains(mode)) return;
    emit(mode);
    await _preferences.setString(storageKey, mode.name);
  }
}
