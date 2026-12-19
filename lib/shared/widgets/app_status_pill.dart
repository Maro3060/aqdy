import 'package:aqdy/core/theme/app_risk_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Small colored pill with an optional dot, fed by [AppRiskColors].
///
/// Used for risk level, clause severity, and countdowns such as \"In 22 days\".
/// Pass [riskLevel] or [severity] to color the pill; pass [showDot] for an
/// 8px unread indicator.
class AppStatusPill extends StatelessWidget {
  const AppStatusPill({
    super.key,
    required this.label,
    this.riskLevel,
    this.severity,
    this.showDot = false,
  });

  /// Label text, e.g. \"Safe\", \"High\", \"In 22 days\".
  final String label;

  /// Risk level: \"safe\", \"caution\", \"danger\".
  final String? riskLevel;

  /// Clause severity: \"low\", \"medium\", \"high\".
  final String? severity;

  /// Shows an 8px primary dot at the start side.
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final risk = theme.extension<AppRiskColors>() ?? AppRiskColors.light;

    final pair = riskLevel != null
        ? risk.forRisk(riskLevel!)
        : severity != null
            ? risk.forSeverity(severity!)
            : null;

    final fill = pair?.container ?? colors.surfaceContainerLow;
    final textColor = pair?.foreground ?? colors.onSurfaceVariant;

    return Container(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: colors.primary,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: textColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}


