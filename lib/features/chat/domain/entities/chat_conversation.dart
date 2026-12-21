import 'package:aqdy/features/chat/domain/entities/chat_job.dart';
import 'package:aqdy/features/chat/domain/entities/chat_message.dart';
import 'package:equatable/equatable.dart';

/// A saved chat loaded from `GET /v1/chats/{chat_id}`, with its stored
/// analyses and the job still running, if any.
class ChatConversation extends Equatable {
  const ChatConversation({
    required this.chatId,
    required this.title,
    required this.messages,
    this.pendingJobId,
    this.pendingJobKind,
    this.analysisFailed = false,
  });

  final String chatId;
  final String title;
  final List<ChatMessage> messages;

  /// Set while a job of this chat is still running; follow its stream.
  final String? pendingJobId;

  /// Kind of [pendingJobId]'s job: an analysis when the last user message
  /// carried files, a follow-up otherwise. Null when no job is pending.
  final ChatJobKind? pendingJobKind;

  /// True when the chat's latest analysis has no stored result and no job is
  /// still running, which means the analysis failed or never completed.
  final bool analysisFailed;

  @override
  List<Object?> get props => [
    chatId,
    title,
    messages,
    pendingJobId,
    pendingJobKind,
    analysisFailed,
  ];
}
