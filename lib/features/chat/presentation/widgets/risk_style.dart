import 'package:aqdy/features/chat/domain/entities/analysis.dart';
import 'package:material_ui/material_ui.dart';

/// Foreground and container colors for a risk level, using the theme's
/// `error` / `tertiary` / `primary` slots until the shared risk extension
/// (G6) lands.
({Color foreground, Color container}) riskColors(
  BuildContext context,
  RiskLevel level,
) {
  final colors = Theme.of(context).colorScheme;
  return switch (level) {
    RiskLevel.danger => (
      foreground: colors.error,
      container: colors.errorContainer,
    ),
    RiskLevel.caution => (
      foreground: colors.tertiary,
      container: colors.tertiary.withValues(alpha: 0.12),
    ),
    RiskLevel.safe => (
      foreground: colors.primary,
      container: colors.primary.withValues(alpha: 0.10),
    ),
  };
}

/// Severity uses the same three colors as the risk levels: high = danger,
/// medium = caution, low = safe.
({Color foreground, Color container}) severityColors(
  BuildContext context,
  ClauseSeverity severity,
) {
  return switch (severity) {
    ClauseSeverity.high => riskColors(context, RiskLevel.danger),
    ClauseSeverity.medium => riskColors(context, RiskLevel.caution),
    ClauseSeverity.low => riskColors(context, RiskLevel.safe),
  };
}

/// Small stadium pill with a colored foreground on its container.
class ChatPill extends StatelessWidget {
  const ChatPill({
    super.key,
    required this.label,
    required this.foreground,
    required this.container,
  });

  final String label;
  final Color foreground;
  final Color container;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 10,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: container,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelMedium?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
