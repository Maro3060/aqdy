import 'package:aqdy/features/chat/domain/entities/chat_attachment.dart';
import 'package:aqdy/features/chat/domain/entities/chat_message.dart';
import 'package:aqdy/features/chat/domain/repositories/attachment_picker.dart';
import 'package:aqdy/features/chat/l10n/generated/chat_l10n_extension.dart';
import 'package:aqdy/features/chat/presentation/cubit/chat_cubit.dart';
import 'package:aqdy/features/chat/presentation/cubit/chat_state.dart';
import 'package:aqdy/features/chat/presentation/widgets/analysis_message_view.dart';
import 'package:aqdy/features/chat/presentation/widgets/attachment_source_sheet.dart';
import 'package:aqdy/features/chat/presentation/widgets/chat_composer.dart';
import 'package:aqdy/features/chat/presentation/widgets/chat_empty_state.dart';
import 'package:aqdy/features/chat/presentation/widgets/chat_error_card.dart';
import 'package:aqdy/features/chat/presentation/widgets/chat_skeleton.dart';
import 'package:aqdy/features/chat/presentation/widgets/follow_up_message_view.dart';
import 'package:aqdy/features/chat/presentation/widgets/user_message_view.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Chat screen (F1-F4): empty state, streaming analysis card with Export PDF,
/// and follow-up answers. Rendered inside the app shell; needs a [ChatCubit]
/// above it.
class ChatPage extends StatefulWidget {
  const ChatPage({super.key, required this.attachmentPicker});

  /// Opens the camera, device file browser or Drive for the attach menu.
  final AttachmentPicker attachmentPicker;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _fillComposer(String text) {
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  void _send() {
    final cubit = context.read<ChatCubit>();
    final text = _controller.text;
    final needsContract =
        cubit.state.chatId == null && cubit.state.pendingAttachments.isEmpty;
    if (!needsContract) _controller.clear();
    cubit.send(text: text);
  }

  Future<void> _pickAttachment() async {
    final source = await showAttachmentSourceSheet(context);
    if (source == null || !mounted) return;

    final List<ChatAttachment> files;
    try {
      files = await widget.attachmentPicker.pickAttachments(source: source);
    } on Exception {
      // No file browser/camera available or the picker failed: nothing to
      // attach.
      return;
    }
    if (files.isEmpty || !mounted) return;
    context.read<ChatCubit>().attach(files);
  }

  void _scrollToBottom() {
    if (!_scrollController.hasClients) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _exportPdf(String analysisId) async {
    final saved = await context.read<ChatCubit>().exportPdf(analysisId);
    if (!mounted || !saved) return;
    final confirmation = context.chatL10n.exportPdfSaved;
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(confirmation)));
  }

  Widget _messageView(ChatMessage message, ChatState state) =>
      switch (message) {
        UserMessage() => UserMessageView(message),
        AnalysisMessage() => AnalysisMessageView(
          message,
          isExporting: state.isExportingPdf,
          onExportPdf: message.analysisId == null
              ? null
              : () => _exportPdf(message.analysisId!),
        ),
        FollowUpMessage() => FollowUpMessageView(message),
      };

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ChatCubit, ChatState>(
      listenWhen: (previous, current) =>
          previous.messages != current.messages ||
          previous.errorCode != current.errorCode,
      listener: (context, state) => _scrollToBottom(),
      builder: (context, state) {
        return SafeArea(
          top: false,
          child: Column(
            children: [
              Expanded(
                child: state.isLoadingChat
                    ? const _ChatLoadingSkeleton()
                    : state.messages.isEmpty && state.errorCode == null
                    ? ChatEmptyState(onSuggestionTap: _fillComposer)
                    : ListView(
                        controller: _scrollController,
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          16,
                          16,
                          16,
                          12,
                        ),
                        children: [
                          for (var i = 0; i < state.messages.length; i++) ...[
                            if (i > 0) const SizedBox(height: 16),
                            _messageView(state.messages[i], state),
                          ],
                          if (state.errorCode != null) ...[
                            if (state.messages.isNotEmpty)
                              const SizedBox(height: 16),
                            ChatErrorCard(
                              code: state.errorCode!,
                              quotaResetAt: state.quotaResetAt,
                            ),
                          ],
                        ],
                      ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 12),
                child: ChatComposer(
                  controller: _controller,
                  state: state,
                  onSend: _send,
                  onAttach: _pickAttachment,
                  onRemoveAttachment: context
                      .read<ChatCubit>()
                      .removeAttachment,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Skeleton shown while a saved chat is loading from the server.
class _ChatLoadingSkeleton extends StatelessWidget {
  const _ChatLoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 12),
      children: const [
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: ChatSkeletonBox(width: 180, height: 44, radius: 16),
        ),
        SizedBox(height: 16),
        ChatSkeletonBox(height: 120, radius: 16),
        SizedBox(height: 16),
        ChatSkeletonLines(lines: 4),
      ],
    );
  }
}
