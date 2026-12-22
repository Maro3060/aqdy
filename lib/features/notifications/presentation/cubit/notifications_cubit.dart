import 'package:aqdy/features/notifications/domain/entities/notification_item.dart';
import 'package:aqdy/features/notifications/domain/notifications_failure.dart';
import 'package:aqdy/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'notifications_state.dart';

/// Manages the notifications feed: list, mark read, mark all read, client-side
/// type filter and cursor pagination. All read-state is tracked locally; the
/// fake data source is stateless, so the cubit owns the `read` flags.
class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit(this._repository) : super(const NotificationsInitial());

  final NotificationsRepository _repository;

  final int _limit = 20;
  String? _cursor;
  NotificationFilter _filter = NotificationFilter.all;
  bool _hasMore = true;
  bool _disposed = false;
  int _requestId = 0;

  /// Current page (empty until the first load succeeds).
  NotificationPage _page = const NotificationPage(
    items: [],
    unreadCount: 0,
    nextCursor: null,
  );

  bool get _closed => _disposed || isClosed;

  /// Filter applied client-side by type.
  NotificationFilter get filter => _filter;

  /// Whether more pages exist.
  bool get hasMore => _hasMore;

  /// Read-only view of the current items.
  List<NotificationItem> get items => _page.items;

  int get unreadCount => _page.unreadCount;

  @override
  Future<void> close() {
    _disposed = true;
    return super.close();
  }

  /// Loads page one with the current filter.
  Future<void> load() => _loadFirstPage();

  /// Loads the next page, appending to the current items.
  Future<void> loadMore() async {
    if (_closed) return;
    if (!_hasMore || _cursor == null) return;
    final current = state;
    if (current is NotificationsLoading || current is NotificationsInitial) {
      return;
    }
    if (current is NotificationsMarkingRead ||
        current is NotificationsMarkingAllRead) {
      return;
    }
    if (current is NotificationsFeedState && current.loadingMore) return;
    if (current is NotificationsError && current.page == null) return;

    final requestId = _requestId;
    final filter = _filter;
    emit(NotificationsLoaded(page: _page, filter: filter, loadingMore: true));

    final result = await _repository.list(
      limit: _limit,
      cursor: _cursor,
      filter: filter,
    );
    if (_closed || requestId != _requestId) return;

    result.when(
      success: (page) {
        final seen = <String>{};
        final items = <NotificationItem>[];
        for (final item in [..._page.items, ...page.items]) {
          if (seen.add(item.notificationId)) items.add(item);
        }
        _page = page.copyWith(items: List.unmodifiable(items));
        _cursor = page.nextCursor;
        _hasMore = page.nextCursor != null;
        emit(NotificationsLoaded(page: _page, filter: _filter));
      },
      failure: (failure) {
        emit(
          NotificationsLoaded(
            page: _page,
            filter: _filter,
            loadMoreError: notificationsErrorOf(failure),
          ),
        );
      },
    );
  }

  /// Changes the client-side filter and restarts from page one.
  Future<void> setFilter(NotificationFilter filter) async {
    if (_closed) return;
    _filter = filter;
    await _loadFirstPage();
  }

  /// Marks [notificationId] as read optimistically, then confirms with the
  /// repository.
  Future<void> markRead(String notificationId) async {
    if (_closed) return;
    final index = _page.items.indexWhere(
      (n) => n.notificationId == notificationId,
    );
    if (index == -1) return;

    final item = _page.items[index];
    if (item.read) return;

    emit(
      NotificationsMarkingRead(
        page: _page,
        filter: _filter,
        notificationId: notificationId,
      ),
    );

    final result = await _repository.markRead(notificationId);
    if (_closed) return;

    result.when(
      success: (_) {
        final items = [..._page.items];
        final latestIndex = items.indexWhere(
          (n) => n.notificationId == notificationId,
        );
        if (latestIndex != -1 && !items[latestIndex].read) {
          items[latestIndex] = items[latestIndex].copyWith(read: true);
          _page = _page.copyWith(
            items: List.unmodifiable(items),
            unreadCount: _page.unreadCount > 0 ? _page.unreadCount - 1 : 0,
          );
        }
        emit(
          NotificationsReadSaved(
            page: _page,
            filter: _filter,
            notificationId: notificationId,
          ),
        );
      },
      failure: (failure) {
        emit(
          NotificationsError(
            notificationsErrorOf(failure),
            page: _page,
            filter: _filter,
          ),
        );
      },
    );
  }

  /// Marks all notifications as read.
  Future<void> markAllRead() async {
    if (_closed) return;
    if (_page.unreadCount <= 0) return;

    emit(NotificationsMarkingAllRead(page: _page, filter: _filter));

    final updated = _page.items.map((n) => n.copyWith(read: true)).toList();
    final updatedPage = _page.copyWith(
      items: List.unmodifiable(updated),
      unreadCount: 0,
    );

    final result = await _repository.markAllRead();
    if (_closed) return;

    result.when(
      success: (_) {
        _page = updatedPage;
        emit(
          NotificationsReadSaved(
            page: updatedPage,
            filter: _filter,
            notificationId: 'all',
          ),
        );
      },
      failure: (failure) {
        emit(
          NotificationsError(
            notificationsErrorOf(failure),
            page: _page,
            filter: _filter,
          ),
        );
      },
    );
  }

  /// Refreshes page one with the current filter.
  Future<void> refresh() => _loadFirstPage();

  Future<void> _loadFirstPage() async {
    if (_closed) return;
    _cursor = null;
    _hasMore = true;
    final requestId = ++_requestId;
    emit(const NotificationsLoading());
    await _fetch(requestId: requestId);
  }

  Future<void> _fetch({required int requestId}) async {
    final result = await _repository.list(
      limit: _limit,
      cursor: _cursor,
      filter: _filter,
    );

    if (_closed || requestId != _requestId) return;

    result.when(
      success: (page) {
        _page = page.copyWith(items: List.unmodifiable(page.items));
        _cursor = page.nextCursor;
        _hasMore = page.nextCursor != null;
        emit(NotificationsLoaded(page: _page, filter: _filter));
      },
      failure: (failure) {
        emit(
          NotificationsError(notificationsErrorOf(failure), filter: _filter),
        );
      },
    );
  }
}
