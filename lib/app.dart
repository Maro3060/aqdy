// PROTECTED shared file. Change only via PR proposal (see AGENTS.md).
//
// app.dart has ONE job: the root widget. It wires the APP-WIDE pieces together:
//   global Blocs/Cubits  ->  theme  ->  router  ->  localization.
// No screens, no feature logic, no hardcoded strings or colors.

import 'package:aqdy/core/l10n/generated/shared_l10n_extension.dart';
import 'package:aqdy/core/l10n/l10n.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/core/router/app_router.dart';
import 'package:aqdy/core/theme/app_theme.dart';
import 'package:aqdy/features/auth/auth_routes.dart';
import 'package:aqdy/features/auth/auth_session.dart';
import 'package:aqdy/shared/widgets/app_shell.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class App extends StatefulWidget {
  const App({super.key, required this.localeCubit, required this.authSession});

  /// App-wide language; resolved from DI in main.dart.
  final LocaleCubit localeCubit;

  /// Signed-in state; the router sends signed-out users to login.
  final AuthSession authSession;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  // Created once so a language change does not rebuild the route stack.
  // Feature route lists are passed in here as each feature delivers them.
  late final AppRouter _appRouter = AppRouter(
    shellBuilder: (context, state, child) => AppShell(child: child),
    standaloneRoutes: authRoutes,
    redirect: widget.authSession.redirect,
    refreshListenable: widget.authSession,
    unknownRouteBuilder: (context, state) => const _UnknownRouteScreen(),
  );

  @override
  void dispose() {
    _appRouter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: widget.localeCubit,
      child: BlocBuilder<LocaleCubit, Locale>(
        builder: (context, locale) => MaterialApp.router(
          title: 'Aqdy AI',
          locale: locale,
          supportedLocales: LocaleCubit.supportedLocales,
          localizationsDelegates: [
            ...featureL10nDelegates,
            ...GlobalMaterialLocalizations.delegates,
          ],
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.system,
          routerConfig: _appRouter.router,
        ),
      ),
    );
  }
}

/// Screen shown when a link points to a path no feature registers.
class _UnknownRouteScreen extends StatelessWidget {
  const _UnknownRouteScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(child: Text(context.sharedL10n.routeNotFound)),
    );
  }
}
