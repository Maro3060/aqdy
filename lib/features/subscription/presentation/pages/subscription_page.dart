import 'package:aqdy/core/theme/app_brand_colors.dart';
import 'package:aqdy/features/subscription/domain/entities/subscription_plan.dart';
import 'package:aqdy/features/subscription/domain/subscription_failure.dart';
import 'package:aqdy/features/subscription/l10n/generated/subscription_l10n.dart';
import 'package:aqdy/features/subscription/l10n/generated/subscription_l10n_extension.dart';
import 'package:aqdy/features/subscription/presentation/cubit/subscription_cubit.dart';
import 'package:aqdy/features/subscription/presentation/cubit/subscription_state.dart';
import 'package:aqdy/features/subscription/presentation/widgets/subscription_messages.dart';
import 'package:aqdy/shared/widgets/app_primary_button.dart';
import 'package:aqdy/shared/widgets/app_status_pill.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Subscription screen: hero card, Standard / Pro tier cards, upgrade CTA.
class SubscriptionPage extends StatefulWidget {
  const SubscriptionPage({super.key, this.onPlanChanged});

  /// Called after a successful plan change so the composition root can refresh
  /// the profile shown by other screens, such as settings.
  final VoidCallback? onPlanChanged;

  @override
  State<SubscriptionPage> createState() => _SubscriptionPageState();
}

class _SubscriptionPageState extends State<SubscriptionPage> {
  @override
  void initState() {
    super.initState();
    context.read<SubscriptionCubit>().load();
  }

  Future<void> _upgradePlan(PlanTier plan) async {
    final cubit = context.read<SubscriptionCubit>();
    final onPlanChanged = widget.onPlanChanged;
    if (cubit.state.isBusy) return;
    final ok = await cubit.upgradePlan(
      plan == PlanTier.pro ? 'pro' : 'standard',
    );
    if (ok) onPlanChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SubscriptionCubit, SubscriptionState>(
      listener: (context, state) {
        final error = state.actionError;
        if (error == null) return;
        final cubit = context.read<SubscriptionCubit>();
        final message = context.subscriptionL10n.errorText(error);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
        cubit.clearActionError();
      },
      builder: (context, state) {
        switch (state.status) {
          case SubscriptionStatus.initial:
            return const SizedBox.shrink();
          case SubscriptionStatus.loading:
            return const Center(child: CircularProgressIndicator());
          case SubscriptionStatus.failure:
            return _LoadError(
              code: state.loadError ?? SubscriptionErrorCode.unknown,
            );
          case SubscriptionStatus.loaded:
            final plan = state.plan;
            if (plan == null) return const SizedBox.shrink();
            return _SubscriptionBody(
              plan: plan,
              busy: state.isBusy,
              onUpgradePlan: _upgradePlan,
            );
        }
      },
    );
  }
}

class _SubscriptionBody extends StatelessWidget {
  const _SubscriptionBody({
    required this.plan,
    required this.busy,
    required this.onUpgradePlan,
  });

  final SubscriptionPlan plan;
  final bool busy;
  final ValueChanged<PlanTier> onUpgradePlan;

  @override
  Widget build(BuildContext context) {
    final l10n = context.subscriptionL10n;

    return SafeArea(
      top: false,
      child: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 32),
        children: [
          _HeroCard(l10n: l10n),
          const SizedBox(height: 16),
          _TierCard(
            title: l10n.planPro,
            subtitle: l10n.planProSubtitle,
            isPro: true,
            isCurrent: plan.isPro,
            busy: busy,
            features: [
              l10n.planProFeatureScans,
              l10n.planProFeatureAnalysis,
              l10n.planProFeaturePriority,
              l10n.planProFeatureExports,
              l10n.planProFeatureReminders,
            ],
            onUpgrade: () => onUpgradePlan(PlanTier.pro),
          ),
          const SizedBox(height: 16),
          _TierCard(
            title: l10n.planStandard,
            subtitle: l10n.planStandardSubtitle,
            isPro: false,
            isCurrent: !plan.isPro,
            busy: busy,
            features: [
              l10n.planStandardFeatureScans,
              l10n.planStandardFeatureSpeed,
              l10n.planStandardFeatureExports,
            ],
            onUpgrade: () => onUpgradePlan(PlanTier.standard),
          ),
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.l10n});

  final SubscriptionL10n l10n;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Material(
      color: colors.surfaceContainerLowest,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(Radius.circular(16)),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 18, 20, 10),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome, size: 24, color: Colors.amber),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.heroTitle,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontFamily: 'IBM Plex Serif',
                      fontWeight: FontWeight.w700,
                      color: colors.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 10, 20, 18),
            child: Text(
              l10n.heroSubtitle,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TierCard extends StatelessWidget {
  const _TierCard({
    required this.title,
    required this.subtitle,
    required this.isPro,
    required this.isCurrent,
    required this.busy,
    required this.features,
    required this.onUpgrade,
  });

  final String title;
  final String subtitle;
  final bool isPro;
  final bool isCurrent;
  final bool busy;
  final List<String> features;
  final VoidCallback onUpgrade;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final brand = theme.extension<AppBrandColors>() ?? AppBrandColors.brand;
    final l10n = context.subscriptionL10n;

    final isHighlighted = isPro;

    return Material(
      color: isHighlighted
          ? colors.primaryContainer
          : colors.surfaceContainerLowest,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(Radius.circular(16)),
        side: BorderSide(
          color: isHighlighted ? colors.primary : colors.outlineVariant,
          width: isHighlighted ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.onSurface,
                  ),
                ),
                if (isPro || isCurrent) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (isPro)
                        Container(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            gradient: brand.gradient,
                            borderRadius: const BorderRadius.all(
                              Radius.circular(12),
                            ),
                          ),
                          child: Text(
                            l10n.planMostPopular,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: brand.onGradient,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      if (isCurrent)
                        AppStatusPill(
                          label: l10n.currentPlan,
                          riskLevel: 'safe',
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  subtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                ...features.map(
                  (feature) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check,
                          size: 18,
                          color: isCurrent
                              ? colors.primary
                              : colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            feature,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (!isCurrent) ...[
                  const SizedBox(height: 16),
                  if (isPro)
                    AppPrimaryButton(
                      label: l10n.upgradeToPro,
                      onPressed: busy ? null : onUpgrade,
                      height: 52,
                    )
                  else
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: OutlinedButton(
                        onPressed: busy ? null : onUpgrade,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: colors.primary,
                          side: BorderSide(color: colors.primary),
                          shape: const StadiumBorder(),
                          textStyle: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        child: Text(l10n.switchToStandard),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.code});

  final SubscriptionErrorCode code;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.subscriptionL10n;

    return Center(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_outlined,
              size: 48,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              l10n.errorText(code),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.read<SubscriptionCubit>().retry(),
              style: FilledButton.styleFrom(
                minimumSize: const Size(120, 44),
                shape: const StadiumBorder(),
              ),
              child: Text(l10n.retry),
            ),
          ],
        ),
      ),
    );
  }
}
