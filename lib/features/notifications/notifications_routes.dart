import 'package:aqdy/core/di/injection.dart';
import 'package:aqdy/core/router/app_routes.dart';
import 'package:aqdy/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:aqdy/features/notifications/presentation/pages/notifications_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// The notifications screen inside the app shell. app.dart passes this to
/// `AppRouter(shellRoutes: ...)`.
///
/// `onOpenChat` is provided by the composition root: it marks the notification
/// read and opens the chat via `AppRoutes.chatFor(chatId)` without importing
/// chat feature code.
final List<RouteBase> notificationsRoutes = [
  GoRoute(
    path: AppRoutes.notifications,
    builder: (context, state) => BlocProvider.value(
      value: getIt<NotificationsCubit>(),
      child: NotificationsPage(
        onOpenChat: (chatId) {
          // The composition root overrides this to navigate to the chat.
          // Default: no-op; chat navigation is a shared route concern.
        },
      ),
    ),
  ),
];
