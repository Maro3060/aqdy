import 'dart:io' show Platform;

import 'package:aqdy/features/reminders/data/reminder_scheduler.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder_page.dart';
import 'package:aqdy/features/reminders/domain/repositories/reminders_repository.dart';

/// Makes the reminder notifications scheduled on this phone match the
/// signed-in user's upcoming reminders on the server.
class ReminderSync {
  ReminderSync(this._repository, this._scheduler, {bool? isIos})
    : _isIos = isIos ?? Platform.isIOS;

  /// iOS keeps at most 64 pending local notifications per app.
  static const _iosLimit = 60;

  final RemindersRepository _repository;
  final ReminderScheduler _scheduler;
  final bool _isIos;

  /// Bumped by every [resync] and [clear], so an older run stops.
  int _run = 0;

  /// Loads every upcoming reminder, then replaces the scheduled ones.
  ///
  /// Keeps what is already scheduled when loading fails (e.g. offline).
  Future<void> resync() async {
    final run = ++_run;
    final reminders = <Reminder>[];
    String? cursor;
    do {
      final result = await _repository.getReminders(
        status: ReminderStatus.upcoming,
        cursor: cursor,
      );
      final page = result.when<ReminderPage?>(
        success: (value) => value,
        failure: (_) => null,
      );
      if (page == null || run != _run) return;
      reminders.addAll(page.items);
      cursor = page.nextCursor;
    } while (cursor != null);

    reminders.sort((a, b) => a.remindAt.compareTo(b.remindAt));
    await _scheduler.cancelAll();
    for (final reminder in _isIos ? reminders.take(_iosLimit) : reminders) {
      if (run != _run) return;
      await _scheduler.schedule(reminder);
    }
  }

  /// Cancels every scheduled reminder, so none fires for the next user.
  Future<void> clear() {
    _run++;
    return _scheduler.cancelAll();
  }
}
