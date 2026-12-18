import 'package:aqdy/core/l10n/generated/shared_l10n_extension.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Top bar of the app, used as `Scaffold.appBar` in place of [AppBar].
///
/// Layout: optional [leading] button, brand mark and title on the start side,
/// then the language switch and the feature's [actions] on the end side. With
/// no [title] it shows the brand "Aqdy AI". The language switch reads and
/// toggles the app-wide
/// [LocaleCubit], so it needs one above it (App provides it).
class AppHeader extends StatelessWidget implements PreferredSizeWidget {
  const AppHeader({
    super.key,
    this.title,
    this.leading,
    this.actions = const [],
    this.brandIcon = Icons.auto_awesome,
  });

  /// Replaces the "Aqdy AI" brand title when set.
  final String? title;

  /// Optional button on the start side before the brand mark, e.g. the
  /// drawer opener in [AppShell].
  final Widget? leading;

  /// Feature buttons shown after the language switch, e.g. [AppHeaderAction].
  final List<Widget> actions;

  final IconData brandIcon;

  static const double height = 64;

  @override
  Size get preferredSize => const Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.sharedL10n;
    final isArabic = context.watch<LocaleCubit>().state.languageCode == 'ar';
    final current = isArabic ? l10n.languageNameAr : l10n.languageNameEn;
    final other = isArabic ? l10n.languageNameEn : l10n.languageNameAr;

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
                if (leading != null) ...[leading!, const SizedBox(width: 8)],
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.08),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(brandIcon, size: 20, color: colors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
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
                ),
                const SizedBox(width: 8),
                Tooltip(
                  message: l10n.languageSwitchTooltip,
                  child: TextButton(
                    onPressed: () => context.read<LocaleCubit>().toggle(),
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
                            text: current,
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
                            text: other,
                            style: TextStyle(color: colors.onSurface),
                          ),
                        ],
                      ),
                      style: theme.textTheme.labelLarge,
                    ),
                  ),
                ),
                for (final action in actions) ...[
                  const SizedBox(width: 8),
                  action,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Round icon button styled for [AppHeader.actions].
class AppHeaderAction extends StatelessWidget {
  const AppHeaderAction({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback? onPressed;

  /// Also the accessibility label; pass a localized string.
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon, size: 20),
      style: IconButton.styleFrom(
        backgroundColor: colors.surfaceContainerHighest,
        foregroundColor: colors.onSurface,
        fixedSize: const Size(40, 40),
        padding: EdgeInsets.zero,
      ),
    );
  }
}
