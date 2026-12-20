import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:aqdy/features/notifications/domain/entities/notification_item.dart';
import 'package:aqdy/features/notifications/domain/repositories/notifications_repository.dart';
import 'notifications_state.dart';

/// Manages the notifications feed: list, mark read, mark all read, client-side
/// type filter. All read-state is tracked locally; the fake data source is
/// stateless, so the cubit owns the `read` flags.
class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit(this._repository) : super(const NotificationsInitial());

  final NotificationsRepository _repository;

  final int _limit = 20;
  String? _cursor;
  NotificationFilter _filter = NotificationFilter.all;
  bool _hasMore = true;
  bool _disposed = false;

  /// Current page (empty until the first load succeeds).
  NotificationPage _page = const NotificationPage(
    items: [],
    unreadCount: 0,
    nextCursor: null,
  );

  /// Filter applied client-side by type.
  NotificationFilter get filter => _filter;

  /// Whether more pages exist.
  bool get hasMore => _hasMore;

  /// Read-only view of the current items.
  List<NotificationItem> get items => _page.items;

  int get unreadCount => _page.unreadCount;

  void dispose() {
    _disposed = true;
  }

  /// Loads page one with the current filter.
  Future<void> load() async {
    _cursor = null;
    _hasMore = true;
    if (_disposed) return;
    emit(const NotificationsLoading());
    await _fetch();
  }

  /// Loads the next page, appending to the current items.
  Future<void> loadMore() async {
    if (!_hasMore || _cursor == null) return;
    if (_disposed) return;
    emit(const NotificationsLoading());
    await _fetch(append: true);
  }

  /// Changes the client-side filter and restarts from page one.
  Future<void> setFilter(NotificationFilter filter) async {
    _filter = filter;
    _cursor = null;
    _hasMore = true;
    if (_disposed) return;
    emit(const NotificationsLoading());
    await _fetch();
  }

  /// Marks [notificationId] as read optimistically, then confirms with the
  /// repository.
  Future<void> markRead(String notificationId) async {
    if (_disposed) return;
    final index = _page.items.indexWhere((n) => n.notificationId == notificationId);
    if (index == -1) return;

    final item = _page.items[index];
    if (item.read) return;

    emit(NotificationsMarkingRead(_page, notificationId));

    final updated = [..._page.items]..[index] = item.copyWith(read: true);
    final updatedPage = _page.copyWith(
      items: List.unmodifiable(updated),
      unreadCount: _page.unreadCount - 1,
    );

    final result = await _repository.markRead(notificationId);
    if (_disposed) return;

    result.when(
      success: (_) {
        _page = updatedPage;
        emit(NotificationsReadSaved(updatedPage, notificationId));
      },
      failure: (failure) {
        emit(NotificationsError(
          failure.message,
          _page.copyWith(
            items: List.unmodifiable(_page.items..[index] = item),
          ),
        ));
      },
    );
  }

  /// Marks all notifications as read.
  Future<void> markAllRead() async {
    if (_disposed) return;
    final unreadItems = _page.items.where((n) => !n.read).toList();
    if (unreadItems.isEmpty) return;

    emit(NotificationsMarkingAllRead(_page));

    final updated = _page.items.map((n) => n.copyWith(read: true)).toList();
    final updatedPage = _page.copyWith(
      items: List.unmodifiable(updated),
      unreadCount: 0,
    );

    final result = await _repository.markAllRead();
    if (_disposed) return;

    result.when(
      success: (_) {
        _page = updatedPage;
        emit(NotificationsReadSaved(updatedPage, 'all'));
      },
      failure: (failure) {
        emit(NotificationsError(
          failure.message,
          _page,
        ));
      },
    );
  }

  /// Refreshes page one with the current filter.
  Future<void> refresh() async {
    _cursor = null;
    _hasMore = true;
    if (_disposed) return;
    emit(const NotificationsLoading());
    await _fetch();
  }

  Future<void> _fetch({bool append = false}) async {
    final result = await _repository.list(
      limit: _limit,
      cursor: _cursor,
      filter: _filter,
    );

    if (_disposed) return;

    result.when(
      success: (page) {
        final items = append ? [..._page.items, ...page.items] : page.items;
        _page = page.copyWith(items: List.unmodifiable(items));
        _cursor = page.nextCursor;
        _hasMore = page.nextCursor != null;
        emit(NotificationsLoaded(page: _page, filter: _filter));
      },
      failure: (failure) {
        emit(NotificationsError(
          failure.message,
          append ? _page : null,
        ));
      },
    );
  }
}
