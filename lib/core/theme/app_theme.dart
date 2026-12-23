// Light/dark themes derived from the Figma tokens in docs/ui-design.md ("Tokens").
//
// Every ColorScheme slot below matches the sampled token exactly. Derived slots
// (primaryContainer, onPrimaryContainer, ...) come from ColorScheme.fromSeed so
// they stay Material-correct; only the token-listed slots are overridden.
//
// Font families: headings use IBM Plex Serif (EN) / Tajawal (AR); body uses
// Fira Sans (EN) / Tajawal (AR). Tajawal .ttf assets are bundled under
// lib/core/fonts/ and declared in pubspec.yaml flutter.fonts, so Arabic text
// renders with Tajawal when the app locale is 'ar'.
import 'package:aqdy/core/theme/app_brand_colors.dart';
import 'package:aqdy/core/theme/app_risk_colors.dart';
import 'package:material_ui/material_ui.dart';

/// App-wide light and dark themes derived from the Aqdy brand colors and Figma tokens.
abstract final class AppTheme {
  static ThemeData light(Locale locale) => _build(Brightness.light, locale);
  static ThemeData dark(Locale locale) => _build(Brightness.dark, locale);

  /// Font family for headings (display*, headline*, title*, app-bar titles), English.
  static const String _headingEn = 'IBM Plex Serif';

  /// Font family for headings, Arabic.
  static const String _headingAr = 'Tajawal';

  /// Font family for body, labels, buttons, fields, English.
  static const String _bodyEn = 'Fira Sans';

  /// Font family for body, labels, buttons, fields, Arabic.
  static const String _bodyAr = 'Tajawal';

  static ThemeData _build(Brightness brightness, Locale locale) {
    final scheme = brightness == Brightness.light
        ? _lightColorScheme
        : _darkColorScheme;
    final isAr = locale.languageCode == 'ar';
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      extensions: [
        AppBrandColors.brand,
        brightness == Brightness.light
            ? AppRiskColors.light
            : AppRiskColors.dark,
      ],
      textTheme: _textTheme(brightness, locale),
      scaffoldBackgroundColor: scheme.surface,
      cardTheme: CardThemeData(
        elevation: 0,
        shadowColor: scheme.shadow.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(16)),
          side: BorderSide(color: scheme.outlineVariant, width: 1),
        ),
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLow,
        contentPadding: const EdgeInsetsDirectional.symmetric(
          horizontal: 16,
          vertical: 18,
        ),
        border: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: scheme.error, width: 1.5),
        ),
        hintStyle: _textStyle(scheme.onSurfaceVariant, brightness, isAr),
        labelStyle: _textStyle(scheme.onSurfaceVariant, brightness, isAr),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        brightness: brightness,
        backgroundColor: scheme.surfaceContainerLow,
        selectedColor: scheme.primary,
        checkmarkColor: scheme.onPrimary,
        labelStyle: _textStyle(scheme.onSurface, brightness, isAr),
        secondaryLabelStyle: _textStyle(
          scheme.onSurfaceVariant,
          brightness,
          isAr,
        ),
        secondarySelectedColor: scheme.primary,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          shape: const StadiumBorder(),
          minimumSize: const Size(0, 52),
          padding: EdgeInsets.zero,
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          disabledBackgroundColor: scheme.surfaceContainerHighest,
          disabledForegroundColor: scheme.onSurfaceVariant.withValues(
            alpha: 0.6,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: const StadiumBorder(),
          minimumSize: const Size(0, 52),
          padding: EdgeInsets.zero,
          side: BorderSide(color: scheme.outlineVariant),
          foregroundColor: scheme.onSurface,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: const StadiumBorder(),
          foregroundColor: scheme.onSurface,
        ),
      ),
    );
  }

  static ColorScheme get _lightColorScheme =>
      ColorScheme.fromSeed(
        seedColor: const Color(0xFF2250D1),
        brightness: Brightness.light,
      ).copyWith(
        surface: const Color(0xFFF7F9FB),
        surfaceContainerLowest: const Color(0xFFFFFFFF),
        surfaceContainerLow: const Color(0xFFF2F4F6),
        surfaceContainer: const Color(0xFFECEEF0),
        outlineVariant: const Color(0xFFE2E8F0),
        onSurface: const Color(0xFF191C1E),
        onSurfaceVariant: const Color(0xFF434654),
        primary: const Color(0xFF2250D1),
        tertiary: const Color(0xFF7C2AD4),
        error: const Color(0xFFDC2626),
        errorContainer: const Color(0xFFFEF2F2),
      );

  static ColorScheme get _darkColorScheme =>
      ColorScheme.fromSeed(
        seedColor: const Color(0xFF6889FF),
        brightness: Brightness.dark,
      ).copyWith(
        surface: const Color(0xFF0F131D),
        surfaceContainerLowest: const Color(0xFF0A0E18),
        surfaceContainerLow: const Color(0xFF171B26),
        surfaceContainer: const Color(0xFF1C1F2A),
        outlineVariant: const Color(0xFF262A35),
        onSurface: const Color(0xFFDFE2F1),
        onSurfaceVariant: const Color(0xFFC4C5D7),
        primary: const Color(0xFF6889FF),
        onPrimary: const Color(0xFFB6C4FF),
        tertiary: const Color(0xFF6A05C2),
        onTertiary: const Color(0xFFD1ABFF),
        error: const Color(0xFFFFB4AB),
        errorContainer: const Color(0xFF93000A),
        onErrorContainer: const Color(0xFFFFFFFF),
      );

  static TextTheme _textTheme(Brightness brightness, Locale locale) {
    final base = brightness == Brightness.light
        ? ThemeData(brightness: Brightness.light).textTheme
        : ThemeData(brightness: Brightness.dark).textTheme;
    final isAr = locale.languageCode == 'ar';
    return base.copyWith(
      displayLarge: _serif(base.displayLarge, brightness, isAr),
      displayMedium: _serif(base.displayMedium, brightness, isAr),
      displaySmall: _serif(base.displaySmall, brightness, isAr),
      headlineLarge: _serif(base.headlineLarge, brightness, isAr),
      headlineMedium: _serif(base.headlineMedium, brightness, isAr),
      headlineSmall: _serif(base.headlineSmall, brightness, isAr),
      titleLarge: _serif(base.titleLarge, brightness, isAr),
      titleMedium: _serif(base.titleMedium, brightness, isAr),
      titleSmall: _serif(base.titleSmall, brightness, isAr),
      bodyLarge: _body(base.bodyLarge, brightness, isAr),
      bodyMedium: _body(base.bodyMedium, brightness, isAr),
      bodySmall: _body(base.bodySmall, brightness, isAr),
      labelLarge: _body(base.labelLarge, brightness, isAr),
      labelMedium: _body(base.labelMedium, brightness, isAr),
      labelSmall: _body(base.labelSmall, brightness, isAr),
    );
  }

  static TextStyle? _serif(TextStyle? style, Brightness brightness, bool isAr) {
    if (style == null) return null;
    return style.copyWith(
      fontFamily: isAr ? _headingAr : _headingEn,
      color: brightness == Brightness.light
          ? const Color(0xFF191C1E)
          : const Color(0xFFDFE2F1),
    );
  }

  static TextStyle? _body(TextStyle? style, Brightness brightness, bool isAr) {
    if (style == null) return null;
    return style.copyWith(
      fontFamily: isAr ? _bodyAr : _bodyEn,
      color: brightness == Brightness.light
          ? const Color(0xFF191C1E)
          : const Color(0xFFDFE2F1),
    );
  }

  static TextStyle _textStyle(Color color, Brightness brightness, bool isAr) {
    return TextStyle(fontFamily: isAr ? _bodyAr : _bodyEn, color: color);
  }
}
