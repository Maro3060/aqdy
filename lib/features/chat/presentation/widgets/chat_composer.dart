import 'package:aqdy/features/chat/domain/entities/chat_attachment.dart';
import 'package:aqdy/features/chat/l10n/generated/chat_l10n_extension.dart';
import 'package:aqdy/features/chat/presentation/chat_messages.dart';
import 'package:aqdy/features/chat/presentation/cubit/chat_state.dart';
import 'package:aqdy/shared/widgets/app_chat_input_bar.dart';
import 'package:material_ui/material_ui.dart';

/// Pending attachment chips, validation message and the shared input bar.
class ChatComposer extends StatelessWidget {
  const ChatComposer({
    super.key,
    required this.controller,
    required this.state,
    required this.onSend,
    required this.onAttach,
    required this.onRemoveAttachment,
  });

  final TextEditingController controller;
  final ChatState state;
  final VoidCallback onSend;
  final VoidCallback onAttach;
  final ValueChanged<ChatAttachment> onRemoveAttachment;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.chatL10n;
    final pending = state.pendingAttachments;
    final issue = state.composerIssue;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (pending.isNotEmpty)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final file in pending)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 240),
                    child: InputChip(
                      avatar: Icon(
                        file.isPdf
                            ? Icons.picture_as_pdf_outlined
                            : Icons.image_outlined,
                        size: 18,
                        color: colors.primary,
                      ),
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              file.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            l10n.fileSize(file.sizeBytes),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      onDeleted: () => onRemoveAttachment(file),
                      deleteButtonTooltipMessage: l10n.removeAttachmentTooltip,
                      backgroundColor: colors.surfaceContainerLow,
                      side: BorderSide(color: colors.outlineVariant),
                      shape: const StadiumBorder(),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
              ],
            ),
          ),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, _) {
            final trimmed = value.text.trim();
            final needsContract = state.needsContract;
            final visibleIssue =
                issue ??
                (needsContract && trimmed.isNotEmpty
                    ? state.chatId == null
                          ? ComposerIssue.contractRequired
                          : ComposerIssue.analysisContractRequired
                    : null);
            final hasContent = trimmed.isNotEmpty || pending.isNotEmpty;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (visibleIssue != null)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(bottom: 8),
                    child: Text(
                      l10n.composerIssueText(visibleIssue),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.error,
                      ),
                    ),
                  ),
                AppChatInputBar(
                  controller: controller,
                  hintText: l10n.inputHint,
                  onSend: onSend,
                  onAttach: onAttach,
                  enabled: true,
                  canSend: !state.isBusy && hasContent && !needsContract,
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
