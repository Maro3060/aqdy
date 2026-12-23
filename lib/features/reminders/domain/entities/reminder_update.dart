import 'package:equatable/equatable.dart';

/// The fields a `PATCH /v1/reminders/{reminder_id}` sends.
class ReminderUpdate extends Equatable {
  const ReminderUpdate({this.name, this.remindAt});

  final String? name;

  /// UTC.
  final DateTime? remindAt;

  bool get isEmpty => name == null && remindAt == null;

  @override
  List<Object?> get props => [name, remindAt];
}
