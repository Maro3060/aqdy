import 'package:aqdy/core/l10n/generated/shared_l10n.dart';
import 'package:aqdy/core/l10n/generated/shared_l10n_extension.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Outlined card with a title, timestamp, message and optional action.
///
/// Title, relative timestamp, message and an optional pill action. Used by the
/// notifications feed and by any screen that shows a one-line update with a
/// follow-up action (e.g. "PDF Export Ready" → "Download PDF").
class OutlinedCard extends StatelessWidget {
  const OutlinedCard({
    super.key,
    required this.title,
    required this.message,
    this.timestamp,
    this.actionLabel,
    this.onActionTap,
    this.onTap,
    this.icon,
  });

  final String title;

  /// Body copy; wraps to as many lines as it needs.
  final String message;

  /// When it happened; shown as relative time ("12 mins ago", then a date
  /// after a week) in the app language. Hidden when null.
  final DateTime? timestamp;

  /// Text of the inline pill action. The action is hidden when null.
  final String? actionLabel;

  final VoidCallback? onActionTap;

  /// Makes the whole card tappable (e.g. to open the notification).
  final VoidCallback? onTap;

  /// Optional leading glyph shown next to the title.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Material(
      color: colors.surface,
      elevation: 1,
      shadowColor: colors.shadow.withValues(alpha: 0.10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 20, color: colors.onSurfaceVariant),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              if (timestamp != null) ...[
                const SizedBox(height: 4),
                Text(
                  _relativeTime(context, timestamp!),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Text(
                message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              if (actionLabel != null) ...[
                const SizedBox(height: 12),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FilledButton(
                    onPressed: onActionTap,
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.primary,
                      foregroundColor: colors.onPrimary,
                      // Standard Material disabled look, so a null
                      // onActionTap reads as disabled at a glance.
                      disabledBackgroundColor: colors.onSurface.withValues(
                        alpha: 0.12,
                      ),
                      disabledForegroundColor: colors.onSurface.withValues(
                        alpha: 0.38,
                      ),
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      minimumSize: const Size(0, 36),
                      textStyle: theme.textTheme.labelLarge,
                      shape: const StadiumBorder(),
                    ),
                    child: Text(actionLabel!),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static String _relativeTime(BuildContext context, DateTime time) {
    final SharedL10n l10n = context.sharedL10n;
    final elapsed = DateTime.now().difference(time);
    if (elapsed.inMinutes < 1) return l10n.timeJustNow;
    if (elapsed.inHours < 1) return l10n.timeMinutesAgo(elapsed.inMinutes);
    if (elapsed.inDays < 1) return l10n.timeHoursAgo(elapsed.inHours);
    if (elapsed.inDays < 7) return l10n.timeDaysAgo(elapsed.inDays);
    return DateFormat.yMMMd(l10n.localeName).format(time);
  }
}
