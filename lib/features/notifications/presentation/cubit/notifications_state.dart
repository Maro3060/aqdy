import 'package:aqdy/features/notifications/domain/entities/notification_item.dart';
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

/// A list request is in flight.
class NotificationsLoading extends NotificationsState {
  const NotificationsLoading();
}

/// The list has loaded successfully.
class NotificationsLoaded extends NotificationsState {
  const NotificationsLoaded({
    required this.page,
    required this.filter,
  });

  final NotificationPage page;
  final NotificationFilter filter;

  @override
  List<Object?> get props => [page, filter];

  /// Items after applying the client-side filter.
  List<NotificationItem> get filteredItems => page.items;

  int get unreadCount => page.unreadCount;
}

/// A request failed.
class NotificationsError extends NotificationsState {
  const NotificationsError(this.message, [this.page]);

  final String message;
  final NotificationPage? page;

  @override
  List<Object?> get props => [message, page];
}

/// Marking a single notification as read.
class NotificationsMarkingRead extends NotificationsState {
  const NotificationsMarkingRead(this.page, this.notificationId);

  final NotificationPage page;
  final String notificationId;

  @override
  List<Object?> get props => [page, notificationId];
}

/// Marking all notifications as read.
class NotificationsMarkingAllRead extends NotificationsState {
  const NotificationsMarkingAllRead(this.page);

  final NotificationPage page;

  @override
  List<Object?> get props => [page];
}

/// A read was saved optimistically (used while waiting for confirmation).
class NotificationsReadSaved extends NotificationsState {
  const NotificationsReadSaved(this.page, this.notificationId);

  final NotificationPage page;
  final String notificationId;

  @override
  List<Object?> get props => [page, notificationId];
}
