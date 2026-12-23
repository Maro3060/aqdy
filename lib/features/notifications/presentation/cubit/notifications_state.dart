import 'package:aqdy/features/notifications/domain/entities/notification_item.dart';
import 'package:aqdy/features/notifications/domain/notifications_failure.dart';
import 'package:equatable/equatable.dart';

abstract class NotificationsState extends Equatable {
  const NotificationsState();

  @override
  List<Object?> get props => [];
}

/// No action has been taken yet.
class NotificationsInitial extends NotificationsState {
  const NotificationsInitial();
}

/// A first-page list request is in flight.
class NotificationsLoading extends NotificationsState {
  const NotificationsLoading();
}

/// Base state for every state that still shows the loaded feed.
abstract class NotificationsFeedState extends NotificationsState {
  const NotificationsFeedState({
    required this.page,
    required this.filter,
    this.loadingMore = false,
    this.loadMoreError,
  });

  final NotificationPage page;
  final NotificationFilter filter;
  final bool loadingMore;
  final NotificationsErrorKind? loadMoreError;

  List<NotificationItem> get items => page.items;

  int get unreadCount => page.unreadCount;

  bool get hasMore => page.nextCursor != null;

  @override
  List<Object?> get props => [page, filter, loadingMore, loadMoreError];
}

/// The list has loaded successfully.
class NotificationsLoaded extends NotificationsFeedState {
  const NotificationsLoaded({
    required super.page,
    required super.filter,
    super.loadingMore,
    super.loadMoreError,
  });
}

/// A request failed. [page] is kept when the failure happened while the feed
/// was already visible (mark read / mark all read), so the list stays on screen.
class NotificationsError extends NotificationsState {
  const NotificationsError(
    this.error, {
    this.page,
    this.filter = NotificationFilter.all,
  });

  final NotificationsErrorKind error;
  final NotificationPage? page;
  final NotificationFilter filter;

  @override
  List<Object?> get props => [error, page, filter];
}

/// Marking a single notification as read.
class NotificationsMarkingRead extends NotificationsFeedState {
  const NotificationsMarkingRead({
    required super.page,
    required super.filter,
    required this.notificationId,
  });

  final String notificationId;

  @override
  List<Object?> get props => [...super.props, notificationId];
}

/// Marking all notifications as read.
class NotificationsMarkingAllRead extends NotificationsFeedState {
  const NotificationsMarkingAllRead({
    required super.page,
    required super.filter,
  });
}

/// A read was saved optimistically (used while waiting for confirmation).
class NotificationsReadSaved extends NotificationsFeedState {
  const NotificationsReadSaved({
    required super.page,
    required super.filter,
    required this.notificationId,
  });

  final String notificationId;

  @override
  List<Object?> get props => [...super.props, notificationId];
}
