import 'package:aqdy/core/l10n/generated/shared_l10n_extension.dart';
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
import 'package:aqdy/shared/widgets/app_bottom_nav.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Chat screen (F1-F4): empty state, streaming analysis card with Export PDF,
/// and follow-up answers. Rendered inside the app shell; needs a [ChatCubit]
/// above it.
class ChatPage extends StatefulWidget {
  const ChatPage({
    super.key,
    required this.attachmentPicker,
    this.onHistory,
    this.onRemindMe,
    this.onSettings,
  });

  /// Opens the camera, device file browser or Drive for the attach menu.
  final AttachmentPicker attachmentPicker;

  /// Bottom-navigation callbacks. The composition root wires these to the
  /// other features' routes once those land.
  final VoidCallback? onHistory;
  final VoidCallback? onRemindMe;
  final VoidCallback? onSettings;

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

  void _onNavTap(int index) {
    switch (index) {
      case 1:
        widget.onHistory?.call();
      case 2:
        widget.onRemindMe?.call();
      case 3:
        widget.onSettings?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final chatL10n = context.chatL10n;
    final sharedL10n = context.sharedL10n;
    final navItems = <AppBottomNavItem>[
      AppBottomNavItem(
        label: chatL10n.navChatLabel,
        icon: Icons.chat_bubble_outline,
        selectedIcon: Icons.chat_bubble,
      ),
      AppBottomNavItem(
        label: sharedL10n.historyLabel,
        icon: Icons.history_outlined,
        selectedIcon: Icons.history,
      ),
      AppBottomNavItem(
        label: sharedL10n.remindMeLabel,
        icon: Icons.alarm_outlined,
        selectedIcon: Icons.alarm,
      ),
      AppBottomNavItem(
        label: sharedL10n.settingsLabel,
        icon: Icons.settings_outlined,
        selectedIcon: Icons.settings,
      ),
    ];

    return BlocConsumer<ChatCubit, ChatState>(
      listenWhen: (previous, current) =>
          previous.messages != current.messages ||
          previous.errorCode != current.errorCode,
      listener: (context, state) => _scrollToBottom(),
      builder: (context, state) {
        return SafeArea(
          top: false,
          // The bottom system inset belongs to AppBottomNav: it extends its
          // surface to the screen edge and pads its labels above the system
          // navigation bar on its own.
          bottom: false,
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
              AppBottomNav(items: navItems, currentIndex: 0, onTap: _onNavTap),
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
