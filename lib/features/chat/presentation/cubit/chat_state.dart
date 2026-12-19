import 'package:aqdy/features/chat/domain/chat_failure.dart';
import 'package:aqdy/features/chat/domain/entities/chat_attachment.dart';
import 'package:aqdy/features/chat/domain/entities/chat_message.dart';
import 'package:equatable/equatable.dart';

/// Composer-level validation messages, shown above the input bar.
enum ComposerIssue {
  contractRequired,
  unsupportedAttachment,
  tooManyAttachments,
  tooLargeAttachment,
}

const _unset = Object();

/// State of the chat screen.
sealed class ChatState extends Equatable {
  const ChatState({
    this.chatId,
    this.messages = const [],
    this.pendingAttachments = const [],
    this.isBusy = false,
    this.isExportingPdf = false,
    this.composerIssue,
    this.errorCode,
  });

  /// The open chat, or null before the first message succeeds.
  final String? chatId;

  final List<ChatMessage> messages;

  /// Files picked for the next message, not sent yet.
  final List<ChatAttachment> pendingAttachments;

  /// True while a send request or its event stream runs.
  final bool isBusy;

  /// True while an analysis PDF is downloading or the save dialog is open.
  final bool isExportingPdf;

  /// Validation message above the input bar, if any.
  final ComposerIssue? composerIssue;

  /// Error of the last send, job or export, shown as a card after the messages.
  final ChatErrorCode? errorCode;

  ChatConversationState copyWith({
    String? chatId,
    List<ChatMessage>? messages,
    List<ChatAttachment>? pendingAttachments,
    bool? isBusy,
    bool? isExportingPdf,
    Object? composerIssue = _unset,
    Object? errorCode = _unset,
  }) {
    return ChatConversationState(
      chatId: chatId ?? this.chatId,
      messages: messages ?? this.messages,
      pendingAttachments: pendingAttachments ?? this.pendingAttachments,
      isBusy: isBusy ?? this.isBusy,
      isExportingPdf: isExportingPdf ?? this.isExportingPdf,
      composerIssue: identical(composerIssue, _unset)
          ? this.composerIssue
          : composerIssue as ComposerIssue?,
      errorCode: identical(errorCode, _unset)
          ? this.errorCode
          : errorCode as ChatErrorCode?,
    );
  }

  @override
  List<Object?> get props => [
    chatId,
    messages,
    pendingAttachments,
    isBusy,
    isExportingPdf,
    composerIssue,
    errorCode,
  ];
}

/// The conversation as currently known: optimistic user messages, streaming
/// answers, pending files and the last error.
final class ChatConversationState extends ChatState {
  const ChatConversationState({
    super.chatId,
    super.messages,
    super.pendingAttachments,
    super.isBusy,
    super.isExportingPdf,
    super.composerIssue,
    super.errorCode,
  });
}
