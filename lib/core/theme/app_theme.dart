// Light/dark themes derived from the Figma tokens in docs/ui-design.md ("Tokens").
//
// Every ColorScheme slot below matches the sampled token exactly. Derived slots
// (primaryContainer, onPrimaryContainer, ...) come from ColorScheme.fromSeed so
// they stay Material-correct; only the token-listed slots are overridden.
//
// Font families: headings use IBM Plex Serif (EN) / Tajawal (AR); body uses
// Fira Sans (EN) / Tajawal (AR). Font .ttf assets are not yet bundled in the
// repo, so fontFamily names are wired into the text theme. Font assets need to
// be added to pubspec.yaml flutter.fonts before they take effect; until then,
// Flutter falls back to the default font.
import 'package:aqdy/core/theme/app_brand_colors.dart';
import 'package:aqdy/core/theme/app_risk_colors.dart';
import 'package:material_ui/material_ui.dart';

/// App-wide light and dark themes derived from the Aqdy brand colors and Figma tokens.
abstract final class AppTheme {
  static final ThemeData light = _build(Brightness.light);
  static final ThemeData dark = _build(Brightness.dark);

  /// Font family for headings (display*, headline*, title*, app-bar titles).
  static const String _headingEn = 'IBM Plex Serif';

  /// Font family for body, labels, buttons, fields.
  static const String _bodyEn = 'Fira Sans';

  static ThemeData _build(Brightness brightness) {
    final scheme = brightness == Brightness.light ? _lightColorScheme : _darkColorScheme;
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      extensions: [AppBrandColors.brand, brightness == Brightness.light ? AppRiskColors.light : AppRiskColors.dark],
      textTheme: _textTheme(brightness),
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
        contentPadding: const EdgeInsetsDirectional.symmetric(horizontal: 16, vertical: 18),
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
        hintStyle: _textStyle(scheme.onSurfaceVariant, brightness),
        labelStyle: _textStyle(scheme.onSurfaceVariant, brightness),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        brightness: brightness,
        backgroundColor: scheme.surfaceContainerLow,
        selectedColor: scheme.primary,
        checkmarkColor: scheme.onPrimary,
        labelStyle: _textStyle(scheme.onSurface, brightness),
        secondaryLabelStyle: _textStyle(scheme.onSurfaceVariant, brightness),
        secondarySelectedColor: scheme.primary,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          shape: const StadiumBorder(),
          minimumSize: const Size(double.infinity, 52),
          padding: EdgeInsets.zero,
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          disabledBackgroundColor: scheme.surfaceContainerHighest,
          disabledForegroundColor: scheme.onSurfaceVariant.withValues(alpha: 0.6),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: const StadiumBorder(),
          minimumSize: const Size(double.infinity, 52),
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

  static ColorScheme get _lightColorScheme => ColorScheme.fromSeed(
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

  static ColorScheme get _darkColorScheme => ColorScheme.fromSeed(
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

  static TextTheme _textTheme(Brightness brightness) {
    final base = brightness == Brightness.light
        ? ThemeData(brightness: Brightness.light).textTheme
        : ThemeData(brightness: Brightness.dark).textTheme;
    return base.copyWith(
      displayLarge: _serif(base.displayLarge, brightness),
      displayMedium: _serif(base.displayMedium, brightness),
      displaySmall: _serif(base.displaySmall, brightness),
      headlineLarge: _serif(base.headlineLarge, brightness),
      headlineMedium: _serif(base.headlineMedium, brightness),
      headlineSmall: _serif(base.headlineSmall, brightness),
      titleLarge: _serif(base.titleLarge, brightness),
      titleMedium: _serif(base.titleMedium, brightness),
      titleSmall: _serif(base.titleSmall, brightness),
      bodyLarge: _body(base.bodyLarge, brightness),
      bodyMedium: _body(base.bodyMedium, brightness),
      bodySmall: _body(base.bodySmall, brightness),
      labelLarge: _body(base.labelLarge, brightness),
      labelMedium: _body(base.labelMedium, brightness),
      labelSmall: _body(base.labelSmall, brightness),
    );
  }

  static TextStyle? _serif(TextStyle? style, Brightness brightness) {
    if (style == null) return null;
    return style.copyWith(
      fontFamily: _headingEn,
      color: brightness == Brightness.light
          ? const Color(0xFF191C1E)
          : const Color(0xFFDFE2F1),
    );
  }

  static TextStyle? _body(TextStyle? style, Brightness brightness) {
    if (style == null) return null;
    return style.copyWith(
      fontFamily: _bodyEn,
      color: brightness == Brightness.light
          ? const Color(0xFF191C1E)
          : const Color(0xFFDFE2F1),
    );
  }

  static TextStyle _textStyle(Color color, Brightness brightness) {
    return TextStyle(
      fontFamily: _bodyEn,
      color: color,
    );
  }
}
