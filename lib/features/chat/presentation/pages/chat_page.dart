import 'package:aqdy/features/chat/domain/entities/chat_message.dart';
import 'package:aqdy/features/chat/presentation/cubit/chat_cubit.dart';
import 'package:aqdy/features/chat/presentation/cubit/chat_state.dart';
import 'package:aqdy/features/chat/presentation/widgets/analysis_message_view.dart';
import 'package:aqdy/features/chat/presentation/widgets/chat_composer.dart';
import 'package:aqdy/features/chat/presentation/widgets/chat_empty_state.dart';
import 'package:aqdy/features/chat/presentation/widgets/chat_error_card.dart';
import 'package:aqdy/features/chat/presentation/widgets/demo_attachment_sheet.dart';
import 'package:aqdy/features/chat/presentation/widgets/follow_up_message_view.dart';
import 'package:aqdy/features/chat/presentation/widgets/user_message_view.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Chat screen (F1-F3): empty state, streaming analysis card and follow-up
/// answers. Rendered inside the app shell; needs a [ChatCubit] above it.
class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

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
    final file = await showDemoAttachmentSheet(context);
    if (file == null || !mounted) return;
    context.read<ChatCubit>().attach([file]);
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

  Widget _messageView(ChatMessage message) => switch (message) {
    UserMessage() => UserMessageView(message),
    AnalysisMessage() => AnalysisMessageView(message),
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
                child: state.messages.isEmpty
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
                            _messageView(state.messages[i]),
                          ],
                          if (state.errorCode != null) ...[
                            if (state.messages.isNotEmpty)
                              const SizedBox(height: 16),
                            ChatErrorCard(code: state.errorCode!),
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
