import 'package:aqdy/core/di/injection.dart';
import 'package:aqdy/core/router/app_routes.dart';
import 'package:aqdy/core/services/notifications/push_service.dart';
import 'package:aqdy/features/reminders/presentation/cubit/reminder_form_cubit.dart';
import 'package:aqdy/features/reminders/presentation/cubit/reminders_cubit.dart';
import 'package:aqdy/features/reminders/presentation/pages/reminders_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// The Remind me screen, rendered inside the app shell. app.dart passes this
/// list to `AppRouter(shellRoutes: ...)` once the reminders route is wired.
final List<RouteBase> remindersRoutes = [
  GoRoute(
    path: AppRoutes.reminders,
    builder: (context, state) => BlocProvider(
      create: (_) => getIt<RemindersCubit>(),
      child: RemindersPage(
        onOpenContract: (chatId) => context.go(AppRoutes.chatFor(chatId)),
        foregroundMessages: getIt.isRegistered<PushClient>()
            ? getIt<PushClient>().foregroundMessages
            : null,
        formCubitBuilder: (initial) =>
            getIt<ReminderFormCubit>(param1: initial),
      ),
    ),
  ),
];
