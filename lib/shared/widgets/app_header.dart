import 'package:material_ui/material_ui.dart';

/// Top header for the app shell.
///
/// Layout: brand mark on the start side, then a language switch pill and a
/// help action on the end side. Every visible string is supplied by the caller
/// so this widget stays localization-agnostic (wire it to l10n at the call
/// site). Colors and text styles come from [Theme].
class AppHeader extends StatelessWidget {
  const AppHeader({
    super.key,
    required this.title,
    required this.badge,
    required this.languageCode,
    required this.languageLabel,
    required this.onLanguageTap,
    required this.onHelpTap,
    this.helpTooltip,
    this.brandIcon = Icons.auto_awesome,
  });

  /// Brand name shown next to the mark, e.g. "Aqdy".
  final String title;

  /// Small accent word next to the brand name, e.g. "AI".
  final String badge;

  /// Current language code shown highlighted in the switch, e.g. "EN".
  final String languageCode;

  /// The other language, shown muted next to [languageCode], e.g. "عربي".
  final String languageLabel;

  final VoidCallback onLanguageTap;
  final VoidCallback onHelpTap;
  final String? helpTooltip;
  final IconData brandIcon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 12),
      child: Row(
        children: [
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
                text: '$title ',
                children: [
                  TextSpan(
                    text: badge,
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
          TextButton(
            onPressed: onLanguageTap,
            style: TextButton.styleFrom(
              backgroundColor: colors.surfaceContainerHighest,
              foregroundColor: colors.onSurface,
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: Size.zero,
            ),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: languageCode,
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
                    text: languageLabel,
                    style: TextStyle(color: colors.onSurface),
                  ),
                ],
              ),
              style: theme.textTheme.labelLarge,
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: onHelpTap,
            tooltip: helpTooltip,
            icon: const Icon(Icons.help_outline, size: 20),
            style: IconButton.styleFrom(
              backgroundColor: colors.surfaceContainerHighest,
              foregroundColor: colors.onSurface,
              fixedSize: const Size(40, 40),
              padding: EdgeInsets.zero,
            ),
          ),
        ],
      ),
    );
  }
}
