import 'package:aqdy/core/theme/app_risk_colors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('light risk colors have correct pairs', () {
    final risk = AppRiskColors.light;

    expect(risk.safe.foreground, const Color(0xFF15803D));
    expect(risk.safe.container, const Color(0xFFD1FAE5));
    expect(risk.caution.foreground, const Color(0xFF92400E));
    expect(risk.caution.container, const Color(0xFFFEF3C7));
    expect(risk.danger.foreground, const Color(0xFFB91C1C));
    expect(risk.danger.container, const Color(0xFFFEE2E2));
  });

  test('dark risk colors have correct pairs', () {
    final risk = AppRiskColors.dark;

    expect(risk.safe.foreground, const Color(0xFF4ADE80));
    expect(risk.safe.container, const Color(0xFF064E3B));
    expect(risk.caution.foreground, const Color(0xFFFBBF24));
    expect(risk.caution.container, const Color(0xFF713F12));
    expect(risk.danger.foreground, const Color(0xFFF87171));
    expect(risk.danger.container, const Color(0xFF7F1D1D));
  });

  test('forRisk maps risk levels correctly', () {
    final risk = AppRiskColors.light;
    expect(risk.forRisk('safe'), risk.safe);
    expect(risk.forRisk('caution'), risk.caution);
    expect(risk.forRisk('danger'), risk.danger);
    expect(risk.forRisk('unknown'), risk.caution);
  });

  test('forSeverity maps severities correctly', () {
    final risk = AppRiskColors.light;
    expect(risk.forSeverity('low'), risk.safe);
    expect(risk.forSeverity('medium'), risk.caution);
    expect(risk.forSeverity('high'), risk.danger);
    expect(risk.forSeverity('unknown'), risk.caution);
  });

  test('copyWith replaces only given pairs', () {
    final original = AppRiskColors.light;
    final copy = original.copyWith(safe: AppRiskColors.dark.safe);
    expect(copy.safe, AppRiskColors.dark.safe);
    expect(copy.caution, original.caution);
    expect(copy.danger, original.danger);
  });

  test('lerp blends colors', () {
    final a = AppRiskColors.light;
    final b = AppRiskColors.dark;
    final mid = a.lerp(b, 0.5);
    expect(mid.safe.foreground, Color.lerp(a.safe.foreground, b.safe.foreground, 0.5));
    expect(mid.safe.container, Color.lerp(a.safe.container, b.safe.container, 0.5));
  });

  test('lerp with non-AppRiskColors returns self', () {
    final a = AppRiskColors.light;
    expect(a.lerp(null, 0.5), same(a));
  });
}
