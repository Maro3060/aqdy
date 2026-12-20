import 'package:equatable/equatable.dart';

import 'reminder.dart';

/// One page of `GET /v1/reminders`.
class ReminderPage extends Equatable {
  const ReminderPage({required this.items, this.nextCursor});

  final List<Reminder> items;

  /// Opaque cursor of the next page; null on the last page.
  final String? nextCursor;

  @override
  List<Object?> get props => [items, nextCursor];
}
