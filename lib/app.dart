// PROTECTED shared file. Change only via PR proposal (see AGENTS.md).
//
// app.dart has ONE job: the root widget. It wires the APP-WIDE pieces together:
//   global Blocs/Cubits  ->  theme  ->  router  ->  localization.
// No screens, no feature logic, no hardcoded strings or colors.

import 'dart:async';

import 'package:aqdy/core/l10n/generated/shared_l10n_extension.dart';
import 'package:aqdy/core/l10n/l10n.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/core/network/connection_cubit.dart';
import 'package:aqdy/core/router/app_router.dart';
import 'package:aqdy/core/router/app_routes.dart';
import 'package:aqdy/core/theme/app_theme.dart';
import 'package:aqdy/core/theme/theme_mode_cubit.dart';
import 'package:aqdy/features/auth/auth_routes.dart';
import 'package:aqdy/features/auth/auth_session.dart';
import 'package:aqdy/features/chat/chat_routes.dart';
import 'package:aqdy/features/history/history_drawer.dart';
import 'package:aqdy/features/notifications/l10n/generated/notifications_l10n_extension.dart';
import 'package:aqdy/features/notifications/notifications_routes.dart';
import 'package:aqdy/features/reminders/data/reminder_sync.dart';
import 'package:aqdy/features/reminders/reminders_routes.dart';
import 'package:aqdy/features/settings/l10n/generated/settings_l10n_extension.dart';
import 'package:aqdy/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:aqdy/features/settings/presentation/cubit/settings_state.dart';
import 'package:aqdy/features/settings/presentation/widgets/settings_header_avatar.dart';
import 'package:aqdy/features/settings/presentation/widgets/settings_profile_footer.dart';
import 'package:aqdy/features/settings/settings_routes.dart';
import 'package:aqdy/features/subscription/l10n/generated/subscription_l10n_extension.dart';
import 'package:aqdy/features/subscription/presentation/cubit/subscription_cubit.dart';
import 'package:aqdy/features/subscription/subscription_routes.dart';
import 'package:aqdy/shared/widgets/app_shell.dart';
import 'package:aqdy/shared/widgets/connection_banner.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class App extends StatefulWidget {
  const App({
    super.key,
    required this.localeCubit,
    required this.authSession,
    this.themeModeCubit,
    this.connectionCubit,
    this.settingsCubit,
    this.subscriptionCubit,
    this.reminderSync,
    this.pushTaps,
  });

  /// App-wide language; resolved from DI in main.dart.
  final LocaleCubit localeCubit;

  /// Signed-in state; the router sends signed-out users to login.
  final AuthSession authSession;

  /// App-wide light/dark/system preference; null keeps the system mode.
  final ThemeModeCubit? themeModeCubit;

  /// Whether the server can be reached; null shows no connection banner.
  final ConnectionCubit? connectionCubit;

  /// Profile and settings actions shared by the shell and settings screen.
  final SettingsCubit? settingsCubit;

  /// Subscription actions shared by the shell and subscription screen.
  final SubscriptionCubit? subscriptionCubit;

  /// Keeps this phone's reminder notifications in step with the signed-in user.
  final ReminderSync? reminderSync;

  /// Push-notification taps from the platform, wired by the composition root.
  /// Each map carries the push data; `chat_id` opens that chat.
  final Stream<Map<String, String>>? pushTaps;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  /// Bumped on every New chat, so the chat route starts over even when it is
  /// already the current route.
  int _newChatCount = 0;

  // Created once so a language change does not rebuild the route stack.
  // Feature route lists are passed in here as each feature delivers them.
  late final AppRouter _appRouter = AppRouter(
    shellBuilder: (context, state, child) {
      void openSettings() => context.go(AppRoutes.settings);
      final onSubscription = state.matchedLocation == AppRoutes.subscription;

      return AppShell(
        title: state.matchedLocation == AppRoutes.settings
            ? context.settingsL10n.settingsTitle
            : state.matchedLocation == AppRoutes.notifications
            ? context.notificationsL10n.navNotificationsLabel
            : onSubscription
            ? context.subscriptionL10n.subscriptionTitle
            : null,
        history: HistoryDrawer(
          onOpenChat: (chatId) => context.go(AppRoutes.chatFor(chatId)),
          onChatDeleted: (chatId) {
            // The server deletes the chat's reminders with it.
            _syncReminders();
            if (state.matchedLocation == AppRoutes.chatFor(chatId)) {
              context.go(AppRoutes.chat);
            }
          },
        ),
        onNewChat: () => context.go(AppRoutes.chat, extra: ++_newChatCount),
        onNotifications: () => context.go(AppRoutes.notifications),
        onRemindMe: () => context.go(AppRoutes.reminders),
        onSetLocale: widget.settingsCubit == null
            ? null
            : (code) => widget.settingsCubit!.updateLocale(code),
        avatar: widget.settingsCubit == null
            ? null
            : SettingsHeaderAvatar(onTap: () => context.go(AppRoutes.settings)),
        profileFooter: widget.settingsCubit == null
            ? null
            : SettingsProfileFooter(onSettings: openSettings),
        onSettings: openSettings,
        showBackArrow: onSubscription,
        onBackTap: onSubscription
            ? () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(AppRoutes.settings);
                }
              }
            : null,
        child: child,
      );
    },
    standaloneRoutes: authRoutes,
    shellRoutes: [
      ...chatRoutes,
      ...remindersRoutes,
      ...notificationsRoutes(
        onOpenChat: (chatId) => _appRouter.router.go(AppRoutes.chatFor(chatId)),
      ),
      if (widget.settingsCubit != null && widget.themeModeCubit != null)
        ...settingsRoutes(
          settingsCubit: widget.settingsCubit!,
          themeModeCubit: widget.themeModeCubit!,
        ),
      if (widget.subscriptionCubit != null)
        ...subscriptionRoutes(
          subscriptionCubit: widget.subscriptionCubit!,
          onPlanChanged: () => widget.settingsCubit?.load(),
        ),
    ],
    redirect: widget.authSession.redirect,
    refreshListenable: widget.authSession,
    unknownRouteBuilder: (context, state) => const _UnknownRouteScreen(),
  );

  @override
  void initState() {
    super.initState();
    widget.authSession.addListener(_onAuthChanged);
    _onAuthChanged();
    if (widget.connectionCubit case final connection?) {
      connection.check();
      _lifecycle = AppLifecycleListener(onResume: connection.check);
    }
    _listenForPushTaps();
  }

  AppLifecycleListener? _lifecycle;
  StreamSubscription<Map<String, String>>? _pushTapSubscription;

  /// Subscribes after the first frame so the router is mounted before a tap
  /// (including a cold-start tap) navigates.
  void _listenForPushTaps() {
    final taps = widget.pushTaps;
    if (taps == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _pushTapSubscription = taps.listen(_onPushTap);
    });
  }

  void _onPushTap(Map<String, String> data) {
    final chatId = data['chat_id'];
    if (chatId == null || chatId.isEmpty) return;
    _appRouter.router.go(AppRoutes.chatFor(chatId));
  }

  /// Back online: loads the profile if it failed while the server was away.
  void _onConnectionChanged(BuildContext context, ConnectionStatus status) {
    final settings = widget.settingsCubit;
    if (status == ConnectionStatus.online &&
        settings?.state.status == SettingsStatus.failure) {
      settings?.load();
    }
  }

  @override
  void didUpdateWidget(covariant App oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.authSession != widget.authSession) {
      oldWidget.authSession.removeListener(_onAuthChanged);
      widget.authSession.addListener(_onAuthChanged);
      _onAuthChanged();
    } else if (oldWidget.settingsCubit != widget.settingsCubit) {
      _onAuthChanged();
    } else if (oldWidget.subscriptionCubit != widget.subscriptionCubit) {
      _onAuthChanged();
    }
    if (oldWidget.pushTaps != widget.pushTaps) {
      _pushTapSubscription?.cancel();
      _pushTapSubscription = null;
      _listenForPushTaps();
    }
  }

  /// Loads the profile on sign-in and clears it on sign-out.
  void _onAuthChanged() {
    final settings = widget.settingsCubit;
    if (settings != null) {
      if (widget.authSession.isSignedIn) {
        settings.load();
      } else {
        settings.reset();
      }
    }
    final subscription = widget.subscriptionCubit;
    if (subscription != null && !widget.authSession.isSignedIn) {
      subscription.reset();
    }
    _syncReminders();
  }

  /// Reschedules the signed-in user's reminders; clears them when signed out.
  void _syncReminders() {
    final reminders = widget.reminderSync;
    if (reminders == null) return;
    unawaited(
      widget.authSession.isSignedIn ? reminders.resync() : reminders.clear(),
    );
  }

  @override
  void dispose() {
    widget.authSession.removeListener(_onAuthChanged);
    _pushTapSubscription?.cancel();
    _lifecycle?.dispose();
    _appRouter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeModeCubit = widget.themeModeCubit;
    final connectionCubit = widget.connectionCubit;
    final settingsCubit = widget.settingsCubit;
    final subscriptionCubit = widget.subscriptionCubit;

    Widget appFor(Locale locale, ThemeMode mode) => MaterialApp.router(
      title: 'Aqdy AI',
      locale: locale,
      supportedLocales: LocaleCubit.supportedLocales,
      localizationsDelegates: [
        ...featureL10nDelegates,
        ...GlobalMaterialLocalizations.delegates,
      ],
      theme: AppTheme.light(locale),
      darkTheme: AppTheme.dark(locale),
      themeMode: mode,
      routerConfig: _appRouter.router,
      builder: connectionCubit == null
          ? null
          : (context, child) => BlocListener<ConnectionCubit, ConnectionStatus>(
              listener: _onConnectionChanged,
              child: ConnectionBanner(child: child!),
            ),
    );

    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: widget.localeCubit),
        if (themeModeCubit != null) BlocProvider.value(value: themeModeCubit),
        if (connectionCubit != null) BlocProvider.value(value: connectionCubit),
        if (settingsCubit != null) BlocProvider.value(value: settingsCubit),
        if (subscriptionCubit != null)
          BlocProvider.value(value: subscriptionCubit),
      ],
      child: BlocConsumer<LocaleCubit, Locale>(
        // Scheduled notifications hold text in the language they were set in.
        listener: (context, locale) => _syncReminders(),
        builder: (context, locale) {
          if (themeModeCubit == null) {
            return appFor(locale, ThemeMode.system);
          }
          return BlocBuilder<ThemeModeCubit, ThemeMode>(
            builder: (context, mode) => appFor(locale, mode),
          );
        },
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
