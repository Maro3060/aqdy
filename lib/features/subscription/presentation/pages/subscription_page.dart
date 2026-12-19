import 'package:aqdy/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:aqdy/features/subscription/domain/entities/subscription_plan.dart';
import 'package:aqdy/features/subscription/domain/subscription_failure.dart';
import 'package:aqdy/features/subscription/l10n/generated/subscription_l10n.dart';
import 'package:aqdy/features/subscription/l10n/generated/subscription_l10n_extension.dart';
import 'package:aqdy/features/subscription/presentation/cubit/subscription_cubit.dart';
import 'package:aqdy/features/subscription/presentation/cubit/subscription_state.dart';
import 'package:aqdy/features/subscription/presentation/widgets/subscription_messages.dart';
import 'package:aqdy/shared/widgets/app_status_pill.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Subscription screen: hero card, Standard / Pro tier cards, upgrade CTA.
class SubscriptionPage extends StatefulWidget {
  const SubscriptionPage({super.key});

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
    final ok = await cubit.upgradePlan(plan == PlanTier.pro ? 'pro' : 'standard');
    if (ok && mounted) {
      // The settings profile holds the same plan; refresh it so the settings
      // screen shows the newly activated plan immediately.
      context.read<SettingsCubit>().load();
    } else if (!ok && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              context.subscriptionL10n.errorText(
                cubit.state.actionError ?? SubscriptionErrorCode.unknown,
              ),
            ),
          ),
        );
    }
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
            subtitle: 'Unlimited scans, deep exploitation & legal loophole '
                'analysis, priority processing, unlimited flattened PDF exports, '
                'and advanced contract reminders',
            isPro: true,
            isCurrent: plan.isPro,
            features: const [
              'Unlimited contract scans',
              'Deep exploitation & legal loophole analysis',
              'Priority processing',
              'Unlimited flattened PDF exports',
              'Advanced contract reminders',
            ],
            onUpgrade: () => onUpgradePlan(PlanTier.pro),
          ),
          const SizedBox(height: 16),
          _TierCard(
            title: l10n.planStandard,
            subtitle: 'Basic contract scans, standard AI speed, limited PDF '
                'exports per month',
            isPro: false,
            isCurrent: !plan.isPro,
            features: const [
              'Basic contract scans',
              'Standard AI speed',
              'Limited PDF exports per month',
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
                const Icon(Icons.auto_awesome, size: 24),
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
    required this.features,
    required this.onUpgrade,
  });

  final String title;
  final String subtitle;
  final bool isPro;
  final bool isCurrent;
  final List<String> features;
  final VoidCallback onUpgrade;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.subscriptionL10n;

    final isHighlighted = isPro;
    final buttonText = isPro
        ? (isCurrent ? l10n.planActive : l10n.upgradeToPro)
        : (isCurrent ? l10n.planActive : l10n.switchToStandard);

    return Material(
      color: isHighlighted ? colors.primaryContainer : colors.surfaceContainerLowest,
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
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.onSurface,
                    ),
                  ),
                ),
                if (isCurrent)
                  AppStatusPill(
                    label: l10n.planActive,
                    riskLevel: 'safe',
                  ),
                if (isPro && !isCurrent)
                  Container(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colors.primary,
                      borderRadius: const BorderRadius.all(Radius.circular(12)),
                    ),
                    child: Text(
                      l10n.planMostPopular,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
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
                          color: isCurrent ? colors.primary : colors.onSurfaceVariant,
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
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: isCurrent
                      ? OutlinedButton(
                          onPressed: null,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: colors.onSurfaceVariant,
                            side: BorderSide(color: colors.outlineVariant),
                            disabledForegroundColor: colors.onSurfaceVariant,
                          ),
                          child: Text(buttonText),
                        )
                      : ElevatedButton(
                          onPressed: onUpgrade,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isPro ? colors.primary : null,
                            foregroundColor: isPro
                                ? colors.onPrimary
                                : colors.onSurface,
                            disabledBackgroundColor:
                                colors.surfaceContainerHighest,
                            disabledForegroundColor:
                                colors.onSurfaceVariant.withValues(alpha: 0.6),
                          ),
                          child: Text(buttonText),
                        ),
                ),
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
