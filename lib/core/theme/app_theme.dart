import 'package:aqdy/core/theme/app_brand_colors.dart';
import 'package:material_ui/material_ui.dart';

/// App-wide light and dark themes derived from the Aqdy brand colors.
abstract final class AppTheme {
  static final ThemeData light = _build(Brightness.light);
  static final ThemeData dark = _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppBrandColors.brand.gradientStart,
        brightness: brightness,
      ),
      extensions: const [AppBrandColors.brand],
    );
  }
}
