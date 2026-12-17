import 'package:material_ui/material_ui.dart';

/// Aqdy brand colors that Material's [ColorScheme] has no slot for.
///
/// Registered in `ThemeData.extensions` (see app.dart). Read it with
/// `Theme.of(context).extension<AppBrandColors>() ?? AppBrandColors.brand`.
@immutable
class AppBrandColors extends ThemeExtension<AppBrandColors> {
  const AppBrandColors({
    required this.gradientStart,
    required this.gradientEnd,
    required this.onGradient,
  });

  /// The Aqdy blue-to-violet brand, the same in light and dark.
  static const brand = AppBrandColors(
    gradientStart: Color(0xFF2B4FE8),
    gradientEnd: Color(0xFF9B2BE8),
    onGradient: Color(0xFFFFFFFF),
  );

  final Color gradientStart;
  final Color gradientEnd;

  /// Text and icons drawn on top of the gradient.
  final Color onGradient;

  /// The brand gradient, running start to end so it flips in RTL.
  LinearGradient get gradient => LinearGradient(
    begin: AlignmentDirectional.centerStart,
    end: AlignmentDirectional.centerEnd,
    colors: [gradientStart, gradientEnd],
  );

  @override
  AppBrandColors copyWith({
    Color? gradientStart,
    Color? gradientEnd,
    Color? onGradient,
  }) {
    return AppBrandColors(
      gradientStart: gradientStart ?? this.gradientStart,
      gradientEnd: gradientEnd ?? this.gradientEnd,
      onGradient: onGradient ?? this.onGradient,
    );
  }

  @override
  AppBrandColors lerp(ThemeExtension<AppBrandColors>? other, double t) {
    if (other is! AppBrandColors) return this;
    return AppBrandColors(
      gradientStart: Color.lerp(gradientStart, other.gradientStart, t)!,
      gradientEnd: Color.lerp(gradientEnd, other.gradientEnd, t)!,
      onGradient: Color.lerp(onGradient, other.onGradient, t)!,
    );
  }
}
