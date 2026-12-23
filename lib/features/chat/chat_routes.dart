import 'package:aqdy/core/di/injection.dart';
import 'package:aqdy/core/router/app_routes.dart';
import 'package:aqdy/features/chat/domain/repositories/attachment_picker.dart';
import 'package:aqdy/features/chat/presentation/cubit/chat_cubit.dart';
import 'package:aqdy/features/chat/presentation/pages/chat_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// The chat screen inside the app shell. app.dart passes this to
/// `AppRouter(shellRoutes: ...)`.
final List<RouteBase> chatRoutes = [
  GoRoute(
    path: AppRoutes.chat,
    builder: (context, state) => BlocProvider(
      // New chat passes a new `extra`, which replaces the current chat.
      key: ValueKey(state.extra),
      create: (_) => getIt<ChatCubit>(),
      child: ChatPage(attachmentPicker: getIt<AttachmentPicker>()),
    ),
  ),
  GoRoute(
    path: AppRoutes.chatWithId,
    builder: (context, state) {
      final chatId = state.pathParameters['id']!;
      return BlocProvider(
        key: ValueKey(chatId),
        create: (_) => getIt<ChatCubit>()..openChat(chatId),
        child: ChatPage(attachmentPicker: getIt<AttachmentPicker>()),
      );
    },
  ),
];
