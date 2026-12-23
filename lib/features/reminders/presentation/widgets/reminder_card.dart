import 'package:aqdy/features/reminders/domain/entities/reminder.dart';
import 'package:aqdy/features/reminders/l10n/generated/reminders_l10n.dart';
import 'package:aqdy/features/reminders/l10n/generated/reminders_l10n_extension.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// One reminder card: status pill, kebab menu, name, linked contract box and
/// the local date-time row.
///
/// Tapping the linked contract box calls [onOpenContract] with the chat id.
/// Until the shared pill and type tokens land, the card uses plain Material
/// widgets and theme colors.
class ReminderCard extends StatelessWidget {
  const ReminderCard({
    super.key,
    required this.reminder,
    required this.now,
    required this.onOpenContract,
    required this.onEdit,
    required this.onDelete,
  });

  final Reminder reminder;

  /// Reference time for the status pill; injected for deterministic tests.
  final DateTime now;

  final ValueChanged<String> onOpenContract;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.remindersL10n;
    final status = _statusOf(l10n, reminder, now);
    final contractTitle = reminder.chatTitle?.trim();
    final title = contractTitle == null || contractTitle.isEmpty
        ? l10n.untitledContract
        : contractTitle;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final dateTime = DateFormat.yMMMd(locale)
        .add_jm()
        .format(reminder.remindAt.toLocal());

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                _StatusPill(label: status.label, colors: status.colors(colors)),
                const Spacer(),
                PopupMenuButton<_CardAction>(
                  tooltip: l10n.moreOptionsTooltip,
                  icon: Icon(Icons.more_horiz, color: colors.onSurfaceVariant),
                  onSelected: (action) => switch (action) {
                    _CardAction.edit => onEdit(),
                    _CardAction.delete => onDelete(),
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: _CardAction.edit,
                      child: Row(
                        children: [
                          const Icon(Icons.edit_outlined, size: 20),
                          const SizedBox(width: 12),
                          Text(l10n.editAction),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: _CardAction.delete,
                      child: Row(
                        children: [
                          Icon(
                            Icons.delete_outline,
                            size: 20,
                            color: colors.error,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            l10n.deleteAction,
                            style: TextStyle(color: colors.error),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            Text(
              reminder.name,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Material(
              color: colors.surfaceContainerHighest,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: colors.outlineVariant),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => onOpenContract(reminder.chatId),
                child: Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.description_outlined,
                        size: 20,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.linkedContractLabel,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              title,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right,
                        size: 20,
                        color: colors.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.schedule_outlined,
                  size: 18,
                  color: colors.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    dateTime,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

enum _CardAction { edit, delete }

enum _PillKind { upcoming, dueNow, sent }

class _StatusLabel {
  const _StatusLabel(this.kind, this.label);

  final _PillKind kind;
  final String label;

  (Color, Color) colors(ColorScheme colors) => switch (kind) {
    _PillKind.sent => (colors.secondaryContainer, colors.onSecondaryContainer),
    _PillKind.dueNow => (colors.errorContainer, colors.onErrorContainer),
    _PillKind.upcoming => (colors.primaryContainer, colors.onPrimaryContainer),
  };
}

_StatusLabel _statusOf(RemindersL10n l10n, Reminder reminder, DateTime now) {
  if (reminder.sent) {
    return _StatusLabel(_PillKind.sent, l10n.statusSent);
  }
  final remaining = reminder.remindAt.toUtc().difference(now.toUtc());
  if (remaining <= Duration.zero) {
    return _StatusLabel(_PillKind.dueNow, l10n.statusDueNow);
  }
  if (remaining < const Duration(days: 1)) {
    if (remaining < const Duration(hours: 1)) {
      final minutes =
          (remaining.inMicroseconds / Duration.microsecondsPerMinute).ceil();
      return _StatusLabel(
        _PillKind.upcoming,
        l10n.statusInMinutes(minutes < 1 ? 1 : minutes),
      );
    }
    final hours = (remaining.inMicroseconds / Duration.microsecondsPerHour)
        .ceil();
    return _StatusLabel(_PillKind.upcoming, l10n.statusInHours(hours));
  }
  final days = (remaining.inMicroseconds / Duration.microsecondsPerDay).ceil();
  return _StatusLabel(_PillKind.upcoming, l10n.statusInDays(days));
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.colors});

  final String label;
  final (Color, Color) colors;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.$1,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 10,
          vertical: 4,
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: colors.$2,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
