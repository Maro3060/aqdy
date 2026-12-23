import 'package:aqdy/features/chat/domain/entities/chat_message.dart';
import 'package:aqdy/features/chat/l10n/generated/chat_l10n_extension.dart';
import 'package:aqdy/features/chat/presentation/widgets/attachment_file_card.dart';
import 'package:aqdy/features/chat/presentation/widgets/chat_meta.dart';
import 'package:material_ui/material_ui.dart';

/// User message: meta row, file cards and a primary bubble aligned to the end
/// side.
class UserMessageView extends StatelessWidget {
  const UserMessageView(this.message, {super.key});

  final UserMessage message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.chatL10n;
    final bubbleShape = BorderRadiusDirectional.only(
      topStart: const Radius.circular(16),
      topEnd: const Radius.circular(16),
      bottomStart: const Radius.circular(16),
      bottomEnd: const Radius.circular(4),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        MessageMeta(
          sender: l10n.youLabel,
          time: messageClockTime(context, message.createdAt),
        ),
        const SizedBox(height: 6),
        for (final file in message.attachments)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 6),
            child: AttachmentFileCard(attachment: file),
          ),
        if (message.attachments.isEmpty && message.fileCount > 0)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 6),
            child: _FileCountCard(count: message.fileCount),
          ),
        if (message.text != null)
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.78,
            ),
            child: Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: colors.primary,
                borderRadius: bubbleShape,
              ),
              child: Text(
                message.text!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onPrimary,
                  height: 1.4,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Stand-in file card for a message reopened from history: the server keeps
/// only the number of files, not their names or sizes.
class _FileCountCard extends StatelessWidget {
  const _FileCountCard({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.chatL10n;

    return Container(
      constraints: const BoxConstraints(maxWidth: 280),
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 10,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.attach_file, size: 18, color: colors.primary),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              l10n.filesCount(count),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelLarge?.copyWith(
                color: colors.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
