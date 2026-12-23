import 'package:aqdy/core/theme/app_brand_colors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const a = AppBrandColors(
    gradientStart: Color(0xFF000000),
    gradientEnd: Color(0xFF000000),
    onGradient: Color(0xFF000000),
  );
  const b = AppBrandColors(
    gradientStart: Color(0xFFFFFFFF),
    gradientEnd: Color(0xFFFFFFFF),
    onGradient: Color(0xFFFFFFFF),
  );

  test('copyWith replaces only the given colors', () {
    final copy = a.copyWith(onGradient: const Color(0xFF123456));

    expect(copy.gradientStart, a.gradientStart);
    expect(copy.gradientEnd, a.gradientEnd);
    expect(copy.onGradient, const Color(0xFF123456));
  });

  test('lerp blends every color', () {
    final mid = a.lerp(b, 0.5);

    expect(
      mid.gradientStart,
      Color.lerp(a.gradientStart, b.gradientStart, 0.5),
    );
    expect(mid.gradientEnd, Color.lerp(a.gradientEnd, b.gradientEnd, 0.5));
    expect(mid.onGradient, Color.lerp(a.onGradient, b.onGradient, 0.5));
  });

  test('lerp with another type keeps this one', () {
    expect(a.lerp(null, 0.5), same(a));
  });

  test('brand gradient runs start to end through the brand colors', () {
    final gradient = AppBrandColors.brand.gradient;

    expect(gradient.begin, AlignmentDirectional.centerStart);
    expect(gradient.end, AlignmentDirectional.centerEnd);
    expect(gradient.colors, [
      AppBrandColors.brand.gradientStart,
      AppBrandColors.brand.gradientEnd,
    ]);
  });
}
