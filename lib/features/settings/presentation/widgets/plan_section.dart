import 'package:aqdy/features/settings/domain/entities/settings_profile.dart';
import 'package:aqdy/features/settings/l10n/generated/settings_l10n_extension.dart';
import 'package:aqdy/shared/widgets/app_status_pill.dart';
import 'package:aqdy/shared/widgets/section_card.dart';
import 'package:material_ui/material_ui.dart';

/// Current plan, "Active" pill and the two monthly usage bars.
class PlanSection extends StatelessWidget {
  const PlanSection({super.key, required this.profile, this.onManagePlan});

  final SettingsProfile profile;
  final VoidCallback? onManagePlan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.settingsL10n;
    final usage = profile.usage;

    return SectionCard(
      title: l10n.planTitle,
      icon: Icons.workspace_premium_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  profile.plan == PlanTier.pro
                      ? l10n.planPro
                      : l10n.planStandard,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.onSurface,
                  ),
                ),
              ),
              AppStatusPill(label: l10n.planActive, riskLevel: 'safe'),
            ],
          ),
          const SizedBox(height: 16),
          _UsageBar(
            label: l10n.usageScans,
            used: usage.scans,
            limit: usage.scansLimit,
          ),
          const SizedBox(height: 14),
          _UsageBar(
            label: l10n.usageExports,
            used: usage.exports,
            limit: usage.exportsLimit,
          ),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              onPressed: onManagePlan,
              icon: const Icon(Icons.arrow_forward, size: 18),
              label: Text(l10n.managePlan),
            ),
          ),
        ],
      ),
    );
  }
}

class _UsageBar extends StatelessWidget {
  const _UsageBar({
    required this.label,
    required this.used,
    required this.limit,
  });

  final String label;
  final int used;
  final int? limit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.settingsL10n;
    final limit = this.limit;
    final value = limit == null
        ? 1.0
        : limit <= 0
        ? 0.0
        : (used / limit).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colors.onSurface,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              limit == null
                  ? l10n.usageUnlimited
                  : l10n.usageRatio(used, limit),
              // A Western-digit fraction must keep LTR order in Arabic RTL.
              textDirection: limit == null ? null : TextDirection.ltr,
              style: theme.textTheme.labelMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: const BorderRadius.all(Radius.circular(6)),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 8,
            backgroundColor: colors.surfaceContainerHighest,
            color: colors.primary,
          ),
        ),
      ],
    );
  }
}
