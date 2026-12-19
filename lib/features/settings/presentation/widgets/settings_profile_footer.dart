import 'package:aqdy/features/settings/domain/entities/settings_profile.dart';
import 'package:aqdy/features/settings/l10n/generated/settings_l10n_extension.dart';
import 'package:aqdy/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:aqdy/features/settings/presentation/cubit/settings_state.dart';
import 'package:aqdy/features/settings/presentation/widgets/profile_avatar.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Account area at the bottom of the drawer: avatar, name, plan and the gear
/// that opens settings. Hidden until the profile has loaded.
class SettingsProfileFooter extends StatelessWidget {
  const SettingsProfileFooter({super.key, this.onSettings});

  final VoidCallback? onSettings;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsCubit, SettingsState>(
      buildWhen: (previous, current) => previous.profile != current.profile,
      builder: (context, state) {
        final profile = state.profile;
        if (profile == null) return const SizedBox.shrink();
        return _FooterRow(profile: profile, onSettings: onSettings);
      },
    );
  }
}

class _FooterRow extends StatelessWidget {
  const _FooterRow({required this.profile, required this.onSettings});

  final SettingsProfile profile;
  final VoidCallback? onSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.settingsL10n;
    final planLabel = profile.plan == PlanTier.pro
        ? l10n.planPro
        : l10n.planStandard;

    return Row(
      children: [
        ProfileAvatar(profile: profile, size: 40),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                profile.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                planLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        if (onSettings != null) ...[
          const SizedBox(width: 8),
          IconButton(
            onPressed: () {
              Navigator.of(context).maybePop();
              onSettings?.call();
            },
            tooltip: l10n.settingsTitle,
            icon: const Icon(Icons.settings_outlined, size: 20),
            style: IconButton.styleFrom(
              foregroundColor: colors.onSurface,
              fixedSize: const Size(40, 40),
              padding: EdgeInsets.zero,
            ),
          ),
        ],
      ],
    );
  }
}
