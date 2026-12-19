import 'package:aqdy/core/di/injection.dart';
import 'package:aqdy/core/router/app_routes.dart';
import 'package:aqdy/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:aqdy/features/settings/presentation/pages/settings_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// The settings screen inside the app shell. app.dart passes these to
/// `AppRouter(shellRoutes: ...)`.
final List<RouteBase> settingsRoutes = [
  GoRoute(
    path: AppRoutes.settings,
    builder: (context, state) => BlocProvider.value(
      value: getIt<SettingsCubit>(),
      child: const SettingsPage(),
    ),
  ),
];
