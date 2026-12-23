import 'package:aqdy/features/chat/domain/chat_failure.dart';
import 'package:aqdy/features/chat/l10n/generated/chat_l10n_extension.dart';
import 'package:aqdy/features/chat/presentation/chat_messages.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Inline error card shown after the messages when a send or job fails.
class ChatErrorCard extends StatelessWidget {
  const ChatErrorCard({super.key, required this.code, this.quotaResetAt});

  final ChatErrorCode code;

  /// Shown as a local time for [ChatErrorCode.quotaExhausted].
  final DateTime? quotaResetAt;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.chatL10n;
    final resetAt = quotaResetAt;
    final text = code == ChatErrorCode.quotaExhausted && resetAt != null
        ? l10n.errorQuotaExhaustedAt(
            DateFormat.jm(l10n.localeName).format(resetAt.toLocal()),
          )
        : l10n.errorText(code);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.error.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, size: 20, color: colors.error),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.errorTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colors.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  text,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onErrorContainer,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
