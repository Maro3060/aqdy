import 'package:material_ui/material_ui.dart';

class RiskColorPair {
  const RiskColorPair({required this.foreground, required this.container});

  final Color foreground;
  final Color container;
}

@immutable
class AppRiskColors extends ThemeExtension<AppRiskColors> {
  const AppRiskColors({
    required this.safe,
    required this.caution,
    required this.danger,
  });

  static const AppRiskColors light = AppRiskColors(
    safe: RiskColorPair(
      foreground: Color(0xFF15803D),
      container: Color(0xFFD1FAE5),
    ),
    caution: RiskColorPair(
      foreground: Color(0xFF92400E),
      container: Color(0xFFFEF3C7),
    ),
    danger: RiskColorPair(
      foreground: Color(0xFFB91C1C),
      container: Color(0xFFFEE2E2),
    ),
  );

  static const AppRiskColors dark = AppRiskColors(
    safe: RiskColorPair(
      foreground: Color(0xFF4ADE80),
      container: Color(0xFF064E3B),
    ),
    caution: RiskColorPair(
      foreground: Color(0xFFFBBF24),
      container: Color(0xFF713F12),
    ),
    danger: RiskColorPair(
      foreground: Color(0xFFF87171),
      container: Color(0xFF7F1D1D),
    ),
  );

  RiskColorPair forRisk(String riskLevel) => switch (riskLevel) {
    'safe' => safe,
    'caution' => caution,
    'danger' => danger,
    _ => caution,
  };

  RiskColorPair forSeverity(String severity) => switch (severity) {
    'low' => safe,
    'medium' => caution,
    'high' => danger,
    _ => caution,
  };

  final RiskColorPair safe;
  final RiskColorPair caution;
  final RiskColorPair danger;

  @override
  AppRiskColors copyWith({
    RiskColorPair? safe,
    RiskColorPair? caution,
    RiskColorPair? danger,
  }) {
    return AppRiskColors(
      safe: safe ?? this.safe,
      caution: caution ?? this.caution,
      danger: danger ?? this.danger,
    );
  }

  @override
  AppRiskColors lerp(ThemeExtension<AppRiskColors>? other, double t) {
    if (other is! AppRiskColors) return this;
    return AppRiskColors(
      safe: _lerp(safe, other.safe, t),
      caution: _lerp(caution, other.caution, t),
      danger: _lerp(danger, other.danger, t),
    );
  }

  static RiskColorPair _lerp(RiskColorPair? a, RiskColorPair? b, double t) {
    if (a == null) return b!;
    if (b == null) return a;
    return RiskColorPair(
      foreground: Color.lerp(a.foreground, b.foreground, t)!,
      container: Color.lerp(a.container, b.container, t)!,
    );
  }
}


