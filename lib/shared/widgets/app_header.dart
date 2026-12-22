import 'package:aqdy/core/l10n/generated/shared_l10n.dart';
import 'package:aqdy/core/l10n/generated/shared_l10n_extension.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Top bar of the app, used as [Scaffold.appBar] in place of [AppBar].
///
/// Supports two modes:
/// - Auth header (default): brand mark, title, language switch, feature actions.
/// - Inner-screen header (showLanguageSwitch: false): menu/back arrow, serif
///   title set by the route, route actions, avatar. No language pill.
///
/// Layout: leading control on the start side, title in the center, then the
/// optional language switch, feature [actions] and the optional [avatar] on
/// the end side. With no [title] it shows the brand \"Aqdy AI\". The language
/// switch reads and toggles the app-wide [LocaleCubit], so it needs one above
/// it (App provides it).
class AppHeader extends StatelessWidget implements PreferredSizeWidget {
  const AppHeader({
    super.key,
    this.title,
    this.actions = const [],
    this.brandIcon = Icons.auto_awesome,
    this.avatar,
    this.showLanguageSwitch = true,
    this.showBackArrow = false,
    this.onBackTap,
    this.onSetLocale,
  });

  /// Replaces the \"Aqdy AI\" brand title when set.
  final String? title;

  /// Feature buttons shown after the language switch (auth header) or after the
  /// title (inner-screen header), e.g. [AppHeaderAction].
  final List<Widget> actions;

  /// Avatar shown at the end of an inner-screen header; tap opens settings.
  final Widget? avatar;

  /// When false, the language switch is omitted (inner-screen header mode).
  final bool showLanguageSwitch;

  /// When true, shows a back arrow instead of the menu icon at the start.
  final bool showBackArrow;

  /// Callback for the back arrow. Required when [showBackArrow] is true.
  final VoidCallback? onBackTap;

  /// Called when the user picks a different language, with the new locale
  /// code (e.g. 'ar' or 'en'). The caller is responsible for saving it to the
  /// server (e.g. via `SettingsCubit.updateLocale`). When null, the language
  /// switch only toggles `LocaleCubit` locally.
  final void Function(String code)? onSetLocale;

  final IconData brandIcon;

  static const double height = 64;

  @override
  Size get preferredSize => const Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.sharedL10n;

    final leading = <Widget>[
      if (showBackArrow)
        Builder(
          builder: (context) => AppHeaderAction(
            icon: Icons.arrow_back,
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: onBackTap,
          ),
        )
      else if (showLanguageSwitch)
        // Auth header: brand mark instead of the menu (no drawer there).
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: colors.primary.withValues(alpha: 0.08),
            shape: BoxShape.circle,
          ),
          child: Icon(brandIcon, size: 20, color: colors.primary),
        )
      else
        Builder(
          builder: (context) => AppHeaderAction(
            icon: Icons.menu,
            tooltip: l10n.openMenuTooltip,
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
    ];

    final titleWidget = Expanded(
      child: Text.rich(
        TextSpan(
          text: title ?? '${l10n.appTitle} ',
          children: [
            if (title == null)
              TextSpan(
                text: l10n.appBadge,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colors.primary,
                ),
              ),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          color: colors.onSurface,
        ),
      ),
    );

    final endActions = <Widget>[
      for (final action in actions) ...[const SizedBox(width: 8), action],
      if (avatar != null) ...[const SizedBox(width: 8), avatar!],
    ];

    return Material(
      color: colors.surface,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: height,
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
            child: Row(
              children: [
                ...leading,
                const SizedBox(width: 12),
                titleWidget,
                if (showLanguageSwitch) ...[
                  const SizedBox(width: 8),
                  Tooltip(
                    message: l10n.languageSwitchTooltip,
                    child: TextButton(
                      onPressed: () {
                        final cubit = context.read<LocaleCubit>();
                        cubit.toggle();
                        if (onSetLocale != null) {
                          onSetLocale!(cubit.state.languageCode);
                        }
                      },
                      style: TextButton.styleFrom(
                        backgroundColor: colors.surfaceContainerHighest,
                        foregroundColor: colors.onSurface,
                        shape: const StadiumBorder(),
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        minimumSize: Size.zero,
                      ),
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: _currentLanguage(context, l10n),
                              style: TextStyle(
                                color: colors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            TextSpan(
                              text: ' / ',
                              style: TextStyle(color: colors.onSurfaceVariant),
                            ),
                            TextSpan(
                              text: _otherLanguage(context, l10n),
                              style: TextStyle(color: colors.onSurface),
                            ),
                          ],
                        ),
                        style: theme.textTheme.labelLarge,
                      ),
                    ),
                  ),
                ],
                for (final action in endActions) action,
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _currentLanguage(BuildContext context, SharedL10n l10n) {
    final isArabic = context.read<LocaleCubit>().state.languageCode == 'ar';
    return isArabic ? l10n.languageNameAr : l10n.languageNameEn;
  }

  static String _otherLanguage(BuildContext context, SharedL10n l10n) {
    final isArabic = context.read<LocaleCubit>().state.languageCode == 'ar';
    return isArabic ? l10n.languageNameEn : l10n.languageNameAr;
  }
}

/// Round icon button styled for [AppHeader.actions].
class AppHeaderAction extends StatelessWidget {
  const AppHeaderAction({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.loading = false,
  });

  final IconData icon;
  final VoidCallback? onPressed;

  /// Also the accessibility label; pass a localized string.
  final String? tooltip;

  /// Shows a small progress indicator and disables the button while true.
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return IconButton(
      onPressed: loading ? null : onPressed,
      tooltip: tooltip,
      icon: loading
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(icon, size: 20),
      style: IconButton.styleFrom(
        backgroundColor: colors.surfaceContainerHighest,
        foregroundColor: colors.onSurface,
        fixedSize: const Size(40, 40),
        padding: EdgeInsets.zero,
      ),
    );
  }
}
