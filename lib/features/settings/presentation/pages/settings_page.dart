import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/core/router/app_routes.dart';
import 'package:aqdy/core/theme/theme_mode_cubit.dart';
import 'package:aqdy/features/settings/domain/entities/settings_profile.dart';
import 'package:aqdy/features/settings/domain/settings_failure.dart';
import 'package:aqdy/features/settings/l10n/generated/settings_l10n_extension.dart';
import 'package:aqdy/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:aqdy/features/settings/presentation/cubit/settings_state.dart';
import 'package:aqdy/features/settings/presentation/widgets/account_switcher_modal.dart';
import 'package:aqdy/features/settings/presentation/widgets/appearance_section.dart';
import 'package:aqdy/features/settings/presentation/widgets/billing_section.dart';
import 'package:aqdy/features/settings/presentation/widgets/language_section.dart';
import 'package:aqdy/features/settings/presentation/widgets/plan_section.dart';
import 'package:aqdy/features/settings/presentation/widgets/profile_card.dart';
import 'package:aqdy/features/settings/presentation/widgets/settings_messages.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Settings screen: profile, appearance, language, plan, billing, delete
/// account, sign out and version footer.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, this.onManagePlan});

  /// Overrides navigation to the subscription route in tests.
  final VoidCallback? onManagePlan;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  @override
  void initState() {
    super.initState();
    context.read<SettingsCubit>().load();
  }

  Future<void> _switchAccount(SettingsProfile profile) async {
    final settingsCubit = context.read<SettingsCubit>();
    await showAccountSwitcherSheet(
      context,
      profile: profile,
      onSignOut: () => settingsCubit.signOut(),
    );
  }

  Future<void> _setLocale(String code) async {
    final settingsCubit = context.read<SettingsCubit>();
    final ok = await settingsCubit.updateLocale(code);
    if (ok && mounted) {
      final localeCubit = context.read<LocaleCubit>();
      await localeCubit.setLocale(Locale(code));
    }
  }

  Future<void> _confirmDeleteAccount() async {
    final settingsCubit = context.read<SettingsCubit>();
    final l10n = context.settingsL10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.deleteAccountTitle),
        content: Text(l10n.deleteAccountBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext)
                  .colorScheme
                  .errorContainer,
              foregroundColor: Theme.of(dialogContext).colorScheme.error,
            ),
            child: Text(l10n.deleteAccountConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await settingsCubit.deleteAccount();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SettingsCubit, SettingsState>(
      listener: (context, state) {
        final error = state.actionError;
        if (error == null) return;
        final settingsCubit = context.read<SettingsCubit>();
        final message = context.settingsL10n.errorText(error);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
        settingsCubit.clearActionError();
      },
      builder: (context, state) {
        switch (state.status) {
          case SettingsStatus.initial:
            // Reset after sign-out/account deletion; the router leaves shortly.
            return const SizedBox.shrink();
          case SettingsStatus.loading:
            return const Center(child: CircularProgressIndicator());
          case SettingsStatus.failure:
            return _LoadError(
              code: state.loadError ?? SettingsErrorCode.unknown,
            );
          case SettingsStatus.loaded:
            final profile = state.profile;
            if (profile == null) return const SizedBox.shrink();
            return _SettingsBody(
              profile: profile,
              busy: state.isBusy,
              onSwitchAccount: () => _switchAccount(profile),
              onDeleteAccount: _confirmDeleteAccount,
              onSignOut: () => context.read<SettingsCubit>().signOut(),
              onSetLocale: _setLocale,
              onManagePlan:
                  widget.onManagePlan ??
                  () => context.go(AppRoutes.subscription),
            );
        }
      },
    );
  }
}

class _SettingsBody extends StatelessWidget {
  const _SettingsBody({
    required this.profile,
    required this.busy,
    required this.onSwitchAccount,
    required this.onDeleteAccount,
    required this.onSignOut,
    required this.onSetLocale,
    required this.onManagePlan,
  });

  final SettingsProfile profile;
  final bool busy;
  final VoidCallback onSwitchAccount;
  final VoidCallback onDeleteAccount;
  final VoidCallback onSignOut;
  final ValueChanged<String> onSetLocale;
  final VoidCallback onManagePlan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.settingsL10n;

    return SafeArea(
      top: false,
      child: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 32),
        children: [
          ProfileCard(profile: profile, onSwitchAccount: onSwitchAccount),
          const SizedBox(height: 16),
          BlocBuilder<ThemeModeCubit, ThemeMode>(
            builder: (context, mode) => AppearanceSection(
              selected: mode,
              onChanged: (mode) => context.read<ThemeModeCubit>().setMode(mode),
            ),
          ),
          const SizedBox(height: 16),
          BlocBuilder<LocaleCubit, Locale>(
            builder: (context, locale) => LanguageSection(
              selectedCode: locale.languageCode,
              onChanged: busy ? null : onSetLocale,
            ),
          ),
          const SizedBox(height: 16),
          PlanSection(profile: profile, onManagePlan: onManagePlan),
          const SizedBox(height: 16),
          const BillingSection(),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: busy ? null : onDeleteAccount,
            icon: const Icon(Icons.delete_outline, size: 20),
            label: Text(l10n.deleteAccount),
            style: OutlinedButton.styleFrom(
              foregroundColor: colors.error,
              side: BorderSide(color: colors.error),
              minimumSize: const Size.fromHeight(52),
              shape: const StadiumBorder(),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: busy ? null : onSignOut,
            icon: const Icon(Icons.logout, size: 20),
            label: Text(l10n.signOut),
            style: FilledButton.styleFrom(
              backgroundColor: colors.errorContainer,
              foregroundColor: colors.error,
              minimumSize: const Size.fromHeight(52),
              shape: const StadiumBorder(),
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: Text(
              l10n.versionLabel,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.code});

  final SettingsErrorCode code;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.settingsL10n;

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
              l10n.loadProfileError,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.errorText(code),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.read<SettingsCubit>().retry(),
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
