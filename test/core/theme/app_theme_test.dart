import 'package:aqdy/core/theme/app_brand_colors.dart';
import 'package:aqdy/core/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final brand = AppBrandColors.brand;

  test('light theme has light brightness and brand colors', () {
    final theme = AppTheme.light;

    expect(theme.brightness, Brightness.light);
    expect(theme.colorScheme.brightness, Brightness.light);
    expect(theme.extension<AppBrandColors>(), brand);
  });

  test('dark theme has dark brightness and brand colors', () {
    final theme = AppTheme.dark;

    expect(theme.brightness, Brightness.dark);
    expect(theme.colorScheme.brightness, Brightness.dark);
    expect(theme.extension<AppBrandColors>(), brand);
  });

  test('both color schemes are seeded from the brand color', () {
    for (final (theme, brightness) in [
      (AppTheme.light, Brightness.light),
      (AppTheme.dark, Brightness.dark),
    ]) {
      final expected = ColorScheme.fromSeed(
        seedColor: brand.gradientStart,
        brightness: brightness,
      );

      expect(theme.colorScheme.primary, expected.primary);
      expect(theme.colorScheme.surface, expected.surface);
    }
  });
}
