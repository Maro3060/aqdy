import 'package:aqdy/core/theme/app_brand_colors.dart';
import 'package:aqdy/core/theme/app_risk_colors.dart';
import 'package:aqdy/core/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final brand = AppBrandColors.brand;

  test('light theme has light brightness and brand colors', () {
    final theme = AppTheme.light(const Locale('en'));

    expect(theme.brightness, Brightness.light);
    expect(theme.colorScheme.brightness, Brightness.light);
    expect(theme.extension<AppBrandColors>(), brand);
    expect(theme.extension<AppRiskColors>(), isA<AppRiskColors>());
  });

  test('dark theme has dark brightness and brand colors', () {
    final theme = AppTheme.dark(const Locale('en'));

    expect(theme.brightness, Brightness.dark);
    expect(theme.colorScheme.brightness, Brightness.dark);
    expect(theme.extension<AppBrandColors>(), brand);
    expect(theme.extension<AppRiskColors>(), isA<AppRiskColors>());
  });

  test('light color scheme matches the Figma tokens', () {
    final scheme = AppTheme.light(const Locale('en')).colorScheme;

    expect(scheme.surface, const Color(0xFFF7F9FB));
    expect(scheme.surfaceContainerLowest, const Color(0xFFFFFFFF));
    expect(scheme.surfaceContainerLow, const Color(0xFFF2F4F6));
    expect(scheme.surfaceContainer, const Color(0xFFECEEF0));
    expect(scheme.outlineVariant, const Color(0xFFE2E8F0));
    expect(scheme.onSurface, const Color(0xFF191C1E));
    expect(scheme.onSurfaceVariant, const Color(0xFF434654));
    expect(scheme.primary, const Color(0xFF2250D1));
    expect(scheme.tertiary, const Color(0xFF7C2AD4));
    expect(scheme.error, const Color(0xFFDC2626));
    expect(scheme.errorContainer, const Color(0xFFFEF2F2));
  });

  test('dark color scheme matches the Figma tokens', () {
    final scheme = AppTheme.dark(const Locale('en')).colorScheme;

    expect(scheme.surface, const Color(0xFF0F131D));
    expect(scheme.surfaceContainerLowest, const Color(0xFF0A0E18));
    expect(scheme.surfaceContainerLow, const Color(0xFF171B26));
    expect(scheme.surfaceContainer, const Color(0xFF1C1F2A));
    expect(scheme.outlineVariant, const Color(0xFF262A35));
    expect(scheme.onSurface, const Color(0xFFDFE2F1));
    expect(scheme.onSurfaceVariant, const Color(0xFFC4C5D7));
    expect(scheme.primary, const Color(0xFF6889FF));
    expect(scheme.onPrimary, const Color(0xFFB6C4FF));
    expect(scheme.tertiary, const Color(0xFF6A05C2));
    expect(scheme.onTertiary, const Color(0xFFD1ABFF));
    expect(scheme.error, const Color(0xFFFFB4AB));
    expect(scheme.errorContainer, const Color(0xFF93000A));
    expect(scheme.onErrorContainer, const Color(0xFFFFFFFF));
  });

  test('light risk colors have safe/caution/danger pairs', () {
    final risk = AppTheme.light(const Locale('en')).extension<AppRiskColors>()!;

    expect(risk.safe.foreground, const Color(0xFF15803D));
    expect(risk.safe.container, const Color(0xFFD1FAE5));
    expect(risk.caution.foreground, const Color(0xFF92400E));
    expect(risk.caution.container, const Color(0xFFFEF3C7));
    expect(risk.danger.foreground, const Color(0xFFB91C1C));
    expect(risk.danger.container, const Color(0xFFFEE2E2));
  });

  test('dark risk colors have safe/caution/danger pairs', () {
    final risk = AppTheme.dark(const Locale('en')).extension<AppRiskColors>()!;

    expect(risk.safe.foreground, const Color(0xFF4ADE80));
    expect(risk.safe.container, const Color(0xFF064E3B));
    expect(risk.caution.foreground, const Color(0xFFFBBF24));
    expect(risk.caution.container, const Color(0xFF713F12));
    expect(risk.danger.foreground, const Color(0xFFF87171));
    expect(risk.danger.container, const Color(0xFF7F1D1D));
  });

  test('risk color extension maps risk levels and severities', () {
    final risk = AppTheme.light(const Locale('en')).extension<AppRiskColors>()!;

    expect(risk.forRisk('safe'), risk.safe);
    expect(risk.forRisk('caution'), risk.caution);
    expect(risk.forRisk('danger'), risk.danger);
    expect(risk.forRisk('unknown'), risk.caution);

    expect(risk.forSeverity('low'), risk.safe);
    expect(risk.forSeverity('medium'), risk.caution);
    expect(risk.forSeverity('high'), risk.danger);
    expect(risk.forSeverity('unknown'), risk.caution);
  });

  test(
    'text theme uses IBM Plex Serif for headings and Fira Sans for body',
    () {
      final theme = AppTheme.light(const Locale('en'));

      expect(theme.textTheme.displayLarge?.fontFamily, 'IBM Plex Serif');
      expect(theme.textTheme.headlineLarge?.fontFamily, 'IBM Plex Serif');
      expect(theme.textTheme.titleLarge?.fontFamily, 'IBM Plex Serif');
      expect(theme.textTheme.bodyLarge?.fontFamily, 'Fira Sans');
      expect(theme.textTheme.labelLarge?.fontFamily, 'Fira Sans');
    },
  );

  test('Arabic light theme uses Tajawal for headings and body', () {
    final theme = AppTheme.light(const Locale('ar'));

    expect(theme.textTheme.displayLarge?.fontFamily, 'Tajawal');
    expect(theme.textTheme.headlineLarge?.fontFamily, 'Tajawal');
    expect(theme.textTheme.titleLarge?.fontFamily, 'Tajawal');
    expect(theme.textTheme.bodyLarge?.fontFamily, 'Tajawal');
    expect(theme.textTheme.labelLarge?.fontFamily, 'Tajawal');
  });

  test('Arabic dark theme uses Tajawal for headings and body', () {
    final theme = AppTheme.dark(const Locale('ar'));

    expect(theme.textTheme.displayLarge?.fontFamily, 'Tajawal');
    expect(theme.textTheme.headlineLarge?.fontFamily, 'Tajawal');
    expect(theme.textTheme.titleLarge?.fontFamily, 'Tajawal');
    expect(theme.textTheme.bodyLarge?.fontFamily, 'Tajawal');
    expect(theme.textTheme.labelLarge?.fontFamily, 'Tajawal');
  });
}
