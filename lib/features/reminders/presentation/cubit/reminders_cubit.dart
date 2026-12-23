import 'package:aqdy/features/reminders/domain/entities/reminder.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder_page.dart';
import 'package:aqdy/features/reminders/domain/reminders_failure.dart';

import 'dart:io' show Platform;
import 'dart:async';

import 'package:aqdy/features/reminders/data/reminder_scheduler.dart';
import 'package:aqdy/features/reminders/domain/repositories/reminders_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// State of the Remind me screen's paged reminder list.
sealed class RemindersState extends Equatable {
  const RemindersState();

  @override
  List<Object?> get props => [];
}

final class RemindersInitial extends RemindersState {
  const RemindersInitial();
}

final class RemindersLoading extends RemindersState {
  const RemindersLoading({required this.status});

  final ReminderStatus status;

  @override
  List<Object?> get props => [status];
}

final class RemindersLoaded extends RemindersState {
  const RemindersLoaded({
    required this.status,
    required this.items,
    this.nextCursor,
    this.loadingMore = false,
    this.loadMoreError,
  });

  final ReminderStatus status;
  final List<Reminder> items;

  /// Opaque cursor of the next page; null on the last page.
  final String? nextCursor;

  final bool loadingMore;

  /// Error of the last page request; the loaded items are kept.
  final RemindersError? loadMoreError;

  @override
  List<Object?> get props => [
    status,
    items,
    nextCursor,
    loadingMore,
    loadMoreError,
  ];
}

final class RemindersLoadFailure extends RemindersState {
  const RemindersLoadFailure({required this.status, required this.error});

  final ReminderStatus status;
  final RemindersError error;

  @override
  List<Object?> get props => [status, error];
}

class RemindersCubit extends Cubit<RemindersState> {
  RemindersCubit(this._repository, [this._scheduler, bool? isIos])
    : _isIos = isIos ?? Platform.isIOS,
      super(const RemindersInitial());

  final RemindersRepository _repository;
  final ReminderScheduler? _scheduler;
  final bool _isIos;

  ReminderStatus _status = ReminderStatus.upcoming;

  /// Bumped on every first-page load so a slow old response is ignored.
  int _requestId = 0;

  ReminderStatus get status => _status;

  Future<void> load() async {
    final status = _status;
    final requestId = ++_requestId;
    emit(RemindersLoading(status: status));
    final result = await _repository.getReminders(status: status);
    if (isClosed || requestId != _requestId) return;
    result.when(
      success: (page) {
        emit(
          RemindersLoaded(
            status: status,
            items: page.items,
            nextCursor: page.nextCursor,
          ),
        );
      },
      failure: (failure) {
        emit(
          RemindersLoadFailure(
            status: status,
            error: remindersErrorOf(failure),
          ),
        );
      },
    );
  }

  Future<void> selectStatus(ReminderStatus status) async {
    if (status == _status &&
        (state is RemindersLoaded || state is RemindersLoading)) {
      return;
    }
    _status = status;
    await load();
  }

  /// Reloads the current tab from its first page.
  Future<void> refresh() => load();

  /// Reloads the current tab without replacing the loaded list while waiting.
  ///
  /// Used for background refreshes (app resume, due-time ticks): the existing
  /// items stay visible and a failed request leaves them untouched.
  Future<void> refreshSilently() async {
    final current = state;
    if (current is RemindersLoading) return;
    if (current is! RemindersLoaded || current.status != _status) {
      await load();
      return;
    }
    if (current.loadingMore) return;

    final status = _status;
    final requestId = ++_requestId;
    final result = await _repository.getReminders(status: status);
    if (isClosed || requestId != _requestId) return;
    result.when(
      success: (page) {
        if (state is! RemindersLoaded || _status != status) return;
        emit(
          RemindersLoaded(
            status: status,
            items: page.items,
            nextCursor: page.nextCursor,
          ),
        );
      },
      failure: (_) {},
    );
  }

  Future<void> loadMore() async {
    final current = state;
    if (current is! RemindersLoaded) return;
    final cursor = current.nextCursor;
    if (cursor == null || current.loadingMore) return;

    final status = current.status;
    final requestId = _requestId;
    emit(
      RemindersLoaded(
        status: status,
        items: current.items,
        nextCursor: cursor,
        loadingMore: true,
      ),
    );

    final result = await _repository.getReminders(
      status: status,
      cursor: cursor,
    );
    if (isClosed || requestId != _requestId) return;
    final latest = state;
    if (latest is! RemindersLoaded || latest.status != status) return;

    result.when(
      success: (page) {
        final seen = <String>{};
        final items = <Reminder>[];
        for (final reminder in [...latest.items, ...page.items]) {
          if (seen.add(reminder.reminderId)) items.add(reminder);
        }
        emit(
          RemindersLoaded(
            status: status,
            items: items,
            nextCursor: page.nextCursor,
          ),
        );
      },
      failure: (failure) {
        emit(
          RemindersLoaded(
            status: status,
            items: latest.items,
            nextCursor: latest.nextCursor,
            loadMoreError: remindersErrorOf(failure),
          ),
        );
      },
    );
  }

  /// Reloads every upcoming reminder from the API, cancels all scheduled
  /// reminder notifications, then reschedules them in order.
  Future<void> resyncScheduledReminders() async {
    final scheduler = _scheduler;
    if (scheduler == null) return;

    final reminders = <Reminder>[];
    String? cursor;
    while (true) {
      final result = await _repository.getReminders(
        status: ReminderStatus.upcoming,
        cursor: cursor,
      );
      if (isClosed) return;
      final page = result.when<ReminderPage?>(
        success: (value) => value,
        failure: (_) => null,
      );
      if (page == null) return;
      reminders.addAll(page.items);
      if (page.nextCursor == null) break;
      cursor = page.nextCursor;
    }

    await scheduler.cancelAll();
    final toSchedule = _isIos
        ? (List<Reminder>.of(reminders)
          ..sort((a, b) => a.remindAt.compareTo(b.remindAt)))
          .take(60)
          .toList()
        : reminders;
    for (final reminder in toSchedule) {
      await scheduler.schedule(reminder);
    }
  }
  ///
  /// Returns the mapped error on failure; the loaded items stay untouched.
  Future<RemindersError?> deleteReminder(String reminderId) async {
    final result = await _repository.deleteReminder(reminderId);
    if (isClosed) return null;
    return result.when<RemindersError?>(
      success: (_) {
        unawaited(_scheduler?.cancel(reminderId));
        final current = state;
        if (current is RemindersLoaded) {
          emit(
            RemindersLoaded(
              status: current.status,
              items: current.items
                  .where((reminder) => reminder.reminderId != reminderId)
                  .toList(),
              nextCursor: current.nextCursor,
              loadingMore: current.loadingMore,
              loadMoreError: current.loadMoreError,
            ),
          );
        }
        return null;
      },
      failure: remindersErrorOf,
    );
  }
}
