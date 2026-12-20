import 'package:aqdy/core/router/app_routes.dart';
import 'package:aqdy/core/theme/theme_mode_cubit.dart';
import 'package:aqdy/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:aqdy/features/settings/presentation/pages/settings_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// The settings screen inside the app shell. app.dart passes the cubits it
/// already provides; `settingsRoutes` does not reach for `getIt`.
List<RouteBase> settingsRoutes({
  required SettingsCubit settingsCubit,
  required ThemeModeCubit themeModeCubit,
}) {
  return [
    GoRoute(
      path: AppRoutes.settings,
      builder: (context, state) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: settingsCubit),
          BlocProvider.value(value: themeModeCubit),
        ],
        child: const SettingsPage(),
      ),
    ),
  ];
}
