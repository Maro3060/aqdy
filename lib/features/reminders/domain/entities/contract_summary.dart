import 'package:equatable/equatable.dart';

/// A chat the user can link a reminder to, from `GET /v1/chats`.
class ContractSummary extends Equatable {
  const ContractSummary({required this.chatId, required this.title});

  final String chatId;

  /// Title of the chat's latest analysis; null while it has none yet.
  final String? title;

  @override
  List<Object?> get props => [chatId, title];
}
