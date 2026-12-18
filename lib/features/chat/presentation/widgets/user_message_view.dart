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
