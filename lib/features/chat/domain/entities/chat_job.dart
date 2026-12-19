import 'package:equatable/equatable.dart';

enum ChatJobKind { analysis, followUp }

/// The `202` body of sending a message (`docs/api-contract.md`).
class ChatJob extends Equatable {
  const ChatJob({
    required this.chatId,
    required this.messageId,
    required this.jobId,
    required this.kind,
  });

  final String chatId;
  final String messageId;
  final String jobId;
  final ChatJobKind kind;

  @override
  List<Object?> get props => [chatId, messageId, jobId, kind];
}
