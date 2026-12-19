import 'package:aqdy/core/l10n/generated/shared_l10n_extension.dart';
import 'package:aqdy/features/chat/domain/entities/chat_message.dart';
import 'package:aqdy/features/chat/l10n/generated/chat_l10n_extension.dart';
import 'package:aqdy/features/chat/presentation/widgets/chat_markdown.dart';
import 'package:aqdy/features/chat/presentation/widgets/chat_meta.dart';
import 'package:aqdy/features/chat/presentation/widgets/chat_skeleton.dart';
import 'package:material_ui/material_ui.dart';

/// F3: plain Markdown bubble for a follow-up answer.
class FollowUpMessageView extends StatelessWidget {
  const FollowUpMessageView(this.message, {super.key});

  final FollowUpMessage message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.chatL10n;
    final shared = context.sharedL10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MessageMeta(
          sender: l10n.assistantName,
          time: relativeChatTime(
            context,
            time: message.createdAt,
            justNow: shared.timeJustNow,
            minutesAgo: shared.timeMinutesAgo,
            hoursAgo: shared.timeHoursAgo,
            daysAgo: shared.timeDaysAgo,
            localeName: shared.localeName,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colors.surfaceContainerLow,
            borderRadius: const BorderRadiusDirectional.only(
              topStart: Radius.circular(16),
              topEnd: Radius.circular(16),
              bottomStart: Radius.circular(4),
              bottomEnd: Radius.circular(16),
            ),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: message.markdown.isNotEmpty
              ? ChatMarkdown(message.markdown)
              : message.isComplete
              ? const SizedBox.shrink()
              : const ChatSkeletonLines(lines: 3),
        ),
      ],
    );
  }
}
