import 'package:aqdy/features/settings/l10n/generated/settings_l10n_extension.dart';
import 'package:aqdy/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:aqdy/features/settings/presentation/cubit/settings_state.dart';
import 'package:aqdy/features/settings/presentation/widgets/profile_avatar.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Avatar at the end of the inner-screen header; taps open settings.
class SettingsHeaderAvatar extends StatelessWidget {
  const SettingsHeaderAvatar({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.settingsL10n;

    return BlocBuilder<SettingsCubit, SettingsState>(
      buildWhen: (previous, current) => previous.profile != current.profile,
      builder: (context, state) {
        final profile = state.profile;
        final avatar = profile == null
            ? Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.person_outline,
                  size: 20,
                  color: colors.primary,
                ),
              )
            : ProfileAvatar(profile: profile, size: 36);

        return Tooltip(
          message: l10n.settingsTitle,
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: avatar,
          ),
        );
      },
    );
  }
}
