import 'package:aqdy/features/notifications/domain/entities/notification_item.dart';
import 'package:aqdy/features/notifications/l10n/generated/notifications_l10n_extension.dart';
import 'package:material_ui/material_ui.dart';

/// A single notification card inside the Notifications screen.
///
/// - Start border colored by type: `analysis_done` primary, `analysis_failed`
///   error, `reminder_due` tertiary.
/// - Type icon, localized title line from `type`, unread dot, relative
///   `created_at`, one body line with the contract/reminder title.
/// - Tapping calls [onTap] (the cubit marks it read and opens the chat).
class NotificationItemCard extends StatelessWidget {
  const NotificationItemCard({
    super.key,
    required this.item,
    required this.onTap,
  });

  final NotificationItem item;
  final VoidCallback onTap;

  IconData _typeIcon() => switch (item.type) {
        'analysis_done' => Icons.check_circle_outline,
        'analysis_failed' => Icons.error_outline,
        _ => Icons.access_alarm,
      };

  Color _borderColor(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return switch (item.type) {
      'analysis_done' => colors.primary,
      'analysis_failed' => colors.error,
      _ => colors.tertiary,
    };
  }

  String _titleLine(BuildContext context) {
    final l10n = context.notificationsL10n;
    return switch (item.type) {
      'analysis_done' => l10n.notificationAnalysisReady,
      'analysis_failed' => l10n.notificationAnalysisFailed,
      _ => l10n.notificationReminderDue,
    };
  }

  String _bodyLine(BuildContext context) {
    final l10n = context.notificationsL10n;
    final title = item.title;
    if (title == null || title.isEmpty) {
      return l10n.notificationFailedGeneric;
    }
    return switch (item.type) {
      'analysis_done' => l10n.notificationReviewReady(title),
      'reminder_due' => l10n.notificationReminderDueBody(title),
      _ => l10n.notificationFailedGeneric,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: const BorderRadius.all(Radius.circular(16)),
        child: Container(
          margin: const EdgeInsetsDirectional.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            color: item.read ? colors.surface : colors.surfaceContainerLowest,
            borderRadius: const BorderRadius.all(Radius.circular(16)),
            border: Border(
              left: BorderSide(
                color: _borderColor(context),
                width: 3,
              ),
            ),
          ),
          child: ListTile(
            contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 12),
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _borderColor(context).withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(_typeIcon(), color: _borderColor(context), size: 20),
            ),
            title: Text(
              _titleLine(context),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: colors.onSurface,
              ),
            ),
            subtitle: Text(
              _bodyLine(context),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (!item.read) ...[
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: colors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
                Text(
                  _relativeTime(item.createdAt),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _relativeTime(DateTime createdAt) {
    final now = DateTime.now().toUtc();
    final diff = now.difference(createdAt);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return createdAt.toString().substring(0, 10);
  }
}
