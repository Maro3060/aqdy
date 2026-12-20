import 'package:aqdy/features/reminders/l10n/generated/reminders_l10n_extension.dart';
import 'package:material_ui/material_ui.dart';

/// Asks the user to confirm deleting a reminder. Returns true only when
/// Delete is tapped; Cancel or dismissing the dialog returns false.
Future<bool> showDeleteReminderDialog(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final l10n = dialogContext.remindersL10n;
      final colors = Theme.of(dialogContext).colorScheme;
      return AlertDialog(
        title: Text(l10n.deleteDialogTitle),
        content: Text(l10n.deleteDialogMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancelButton),
          ),
          FilledButton(
            key: const Key('delete-confirm'),
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.deleteAction),
          ),
        ],
      );
    },
  );
  return confirmed ?? false;
}
