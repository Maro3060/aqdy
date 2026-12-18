import 'package:equatable/equatable.dart';

/// Which list a reminder belongs to: not sent yet, or already sent.
enum ReminderStatus { upcoming, past }

/// One reminder from `/v1/reminders`.
class Reminder extends Equatable {
  const Reminder({
    required this.reminderId,
    required this.name,
    required this.chatId,
    required this.chatTitle,
    required this.remindAt,
    required this.sent,
    required this.createdAt,
  });

  final String reminderId;
  final String name;
  final String chatId;

  /// The chat's current title; null while its first analysis has no title.
  final String? chatTitle;

  /// When the reminder is due, in UTC.
  final DateTime remindAt;

  final bool sent;
  final DateTime createdAt;

  @override
  List<Object?> get props => [
    reminderId,
    name,
    chatId,
    chatTitle,
    remindAt,
    sent,
    createdAt,
  ];
}
