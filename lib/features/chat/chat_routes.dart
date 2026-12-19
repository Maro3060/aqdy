import 'package:aqdy/core/di/injection.dart';
import 'package:aqdy/core/router/app_routes.dart';
import 'package:aqdy/features/chat/domain/repositories/attachment_picker.dart';
import 'package:aqdy/features/chat/presentation/cubit/chat_cubit.dart';
import 'package:aqdy/features/chat/presentation/pages/chat_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// The chat screen inside the app shell. app.dart passes this to
/// `AppRouter(shellRoutes: ...)`.
final List<RouteBase> chatRoutes = [
  GoRoute(
    path: AppRoutes.chat,
    builder: (context, state) => BlocProvider(
      create: (_) => getIt<ChatCubit>(),
      child: ChatPage(attachmentPicker: getIt<AttachmentPicker>()),
    ),
  ),
];
