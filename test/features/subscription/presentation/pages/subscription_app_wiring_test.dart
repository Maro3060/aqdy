import 'dart:async';

import 'package:aqdy/app.dart';
import 'package:aqdy/core/di/injection.dart';
import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/core/router/app_routes.dart';
import 'package:aqdy/core/theme/theme_mode_cubit.dart';
import 'package:aqdy/features/auth/auth_session.dart';
import 'package:aqdy/features/auth/domain/usecases/sign_in.dart';
import 'package:aqdy/features/auth/presentation/cubit/login_cubit.dart';
import 'package:aqdy/features/auth/presentation/cubit/password_reset_cubit.dart';
import 'package:aqdy/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:aqdy/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:aqdy/features/settings/presentation/pages/settings_page.dart';
import 'package:aqdy/features/subscription/data/repositories/subscription_repository_impl.dart';
import 'package:aqdy/features/subscription/presentation/cubit/subscription_cubit.dart';
import 'package:aqdy/features/subscription/presentation/pages/subscription_page.dart';
import 'package:aqdy/shared/widgets/app_primary_button.dart';
import 'package:aqdy/shared/widgets/app_shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/fake_feature_dependencies.dart';
import '../../../../helpers/memory_preferences_store.dart';
import '../../../auth/helpers/fakes.dart';
import '../../../settings/helpers/fakes.dart' as settings_fakes;
import '../../helpers/fakes.dart' as subscription_fakes;

class _AppHarness {
  _AppHarness({bool signedIn = true}) {
    auth = FakeAuthRepository()..currentUser = signedIn ? testUser : null;
    authSession = AuthSession(auth);
    settingsSource = settings_fakes.FakeSettingsDataSource();
    account = settings_fakes.FakeAccountAuth();
    settingsCubit = SettingsCubit(
      SettingsRepositoryImpl(settingsSource, account, const FailureMapper()),
    );
    subscriptionSource = subscription_fakes.FakeSubscriptionDataSource();
    subscriptionCubit = SubscriptionCubit(
      SubscriptionRepositoryImpl(subscriptionSource, const FailureMapper()),
    );
  }

  final prefs = MemoryPreferencesStore();
  late final LocaleCubit localeCubit = LocaleCubit(prefs);
  late final ThemeModeCubit themeCubit = ThemeModeCubit(prefs);
  late final FakeAuthRepository auth;
  late final AuthSession authSession;
  late final settings_fakes.FakeSettingsDataSource settingsSource;
  late final settings_fakes.FakeAccountAuth account;
  late final SettingsCubit settingsCubit;
  late final subscription_fakes.FakeSubscriptionDataSource subscriptionSource;
  late final SubscriptionCubit subscriptionCubit;

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    registerFakeFeatureDependencies(getIt);
    getIt
      ..registerSingleton<SettingsCubit>(settingsCubit)
      ..registerFactory(() => LoginCubit(SignIn(auth, FakeProfileRepository())))
      ..registerFactory(() => PasswordResetCubit(auth));
    await tester.pumpWidget(
      App(
        localeCubit: localeCubit,
        authSession: authSession,
        themeModeCubit: themeCubit,
        settingsCubit: settingsCubit,
        subscriptionCubit: subscriptionCubit,
      ),
    );
    await tester.pumpAndSettle();
  }

  void dispose() {
    authSession.dispose();
    localeCubit.close();
    themeCubit.close();
    settingsCubit.close();
    subscriptionCubit.close();
  }
}

void main() {
  tearDown(() => getIt.reset());

  testWidgets(
    'sign-in loads settings only; Manage plan loads subscription once',
    (tester) async {
      final harness = _AppHarness();
      addTearDown(harness.dispose);
      await harness.pump(tester);

      expect(harness.settingsSource.calls, ['getMe']);
      expect(harness.subscriptionSource.calls, isEmpty);

      GoRouter.of(tester.element(find.byType(AppShell))).go(AppRoutes.settings);
      await tester.pumpAndSettle();

      expect(find.byType(SettingsPage), findsOneWidget);
      expect(harness.subscriptionSource.calls, isEmpty);

      await tester.tap(find.text('Manage plan'));
      await tester.pumpAndSettle();

      expect(find.byType(SubscriptionPage), findsOneWidget);
      expect(harness.subscriptionSource.calls, ['getPlan']);
    },
  );

  testWidgets(
    'subscription header shows title and back arrow; back returns to settings',
    (tester) async {
      final harness = _AppHarness();
      addTearDown(harness.dispose);
      await harness.pump(tester);

      GoRouter.of(tester.element(find.byType(AppShell))).go(AppRoutes.settings);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Manage plan'));
      await tester.pumpAndSettle();

      expect(find.text('Subscription'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
      expect(find.byIcon(Icons.menu), findsNothing);

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      expect(find.byType(SettingsPage), findsOneWidget);
      expect(find.byType(SubscriptionPage), findsNothing);
    },
  );

  testWidgets('system back on subscription returns to settings', (
    tester,
  ) async {
    final harness = _AppHarness();
    addTearDown(harness.dispose);
    await harness.pump(tester);

    GoRouter.of(tester.element(find.byType(AppShell))).go(AppRoutes.settings);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manage plan'));
    await tester.pumpAndSettle();
    expect(find.byType(SubscriptionPage), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(SettingsPage), findsOneWidget);
    expect(find.byType(SubscriptionPage), findsNothing);
  });

  testWidgets('system back closes an open drawer before leaving subscription', (
    tester,
  ) async {
    final harness = _AppHarness();
    addTearDown(harness.dispose);
    await harness.pump(tester);

    GoRouter.of(tester.element(find.byType(AppShell)))
        .go(AppRoutes.subscription);
    await tester.pumpAndSettle();
    final scaffold = tester.state<ScaffoldState>(find.byType(Scaffold));
    scaffold.openDrawer();
    await tester.pumpAndSettle();
    expect(scaffold.isDrawerOpen, isTrue);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(SubscriptionPage), findsOneWidget);
    expect(scaffold.isDrawerOpen, isFalse);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(SettingsPage), findsOneWidget);
    expect(find.byType(SubscriptionPage), findsNothing);
  });

  testWidgets('leaving subscription mid-upgrade refreshes settings later', (
    tester,
  ) async {
    final harness = _AppHarness();
    addTearDown(harness.dispose);
    final gate = harness.subscriptionSource.updateGate = Completer<void>();
    await harness.pump(tester);

    GoRouter.of(tester.element(find.byType(AppShell))).go(AppRoutes.settings);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manage plan'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(AppPrimaryButton));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    final afterBack = harness.settingsSource.calls.length;

    gate.complete();
    await tester.pumpAndSettle();

    expect(harness.settingsSource.calls.length, afterBack + 1);
    expect(harness.subscriptionCubit.state.plan?.isPro, isTrue);
  });

  testWidgets(
    'upgrade finishing during a language change keeps settings usable',
    (tester) async {
      final harness = _AppHarness();
      addTearDown(harness.dispose);
      final upgradeGate = harness.subscriptionSource.updateGate =
          Completer<void>();
      await harness.pump(tester);

      GoRouter.of(tester.element(find.byType(AppShell))).go(AppRoutes.settings);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Manage plan'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(AppPrimaryButton));
      await tester.pump();

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsPage), findsOneWidget);

      final localeGate = harness.settingsSource.updateGate = Completer<void>();
      await tester.tap(find.text('العربية'));
      await tester.pump();
      expect(harness.settingsCubit.state.isBusy, isTrue);

      upgradeGate.complete();
      await tester.pump();
      expect(harness.localeCubit.state.languageCode, 'ar');
      expect(harness.settingsCubit.state.isBusy, isTrue);

      localeGate.complete();
      await tester.pumpAndSettle();

      expect(harness.localeCubit.state, const Locale('ar'));
      expect(harness.settingsCubit.state.isBusy, isFalse);
      expect(harness.settingsCubit.state.profile?.locale, 'ar');
    },
  );

  testWidgets('upgrading refreshes the settings profile', (tester) async {
    final harness = _AppHarness();
    addTearDown(harness.dispose);
    await harness.pump(tester);

    GoRouter.of(tester.element(find.byType(AppShell))).go(AppRoutes.settings);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manage plan'));
    await tester.pumpAndSettle();

    final before = harness.settingsSource.calls.length;
    await tester.tap(find.byType(AppPrimaryButton));
    await tester.pumpAndSettle();

    expect(harness.subscriptionSource.calls, ['getPlan', 'upgradePlan:pro']);
    expect(harness.settingsSource.calls.length, before + 1);
    expect(harness.subscriptionCubit.state.plan?.isPro, isTrue);
  });

  testWidgets('deep-linked subscription back arrow falls back to settings', (
    tester,
  ) async {
    final harness = _AppHarness();
    addTearDown(harness.dispose);
    await harness.pump(tester);

    GoRouter.of(tester.element(find.byType(AppShell)))
        .go(AppRoutes.subscription);
    await tester.pumpAndSettle();

    expect(find.byType(SubscriptionPage), findsOneWidget);
    expect(find.text('Subscription'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    expect(find.byType(SettingsPage), findsOneWidget);
    expect(find.byType(SubscriptionPage), findsNothing);
  });

  testWidgets('sign-out clears the loaded subscription plan', (tester) async {
    final harness = _AppHarness();
    addTearDown(harness.dispose);
    await harness.pump(tester);

    GoRouter.of(tester.element(find.byType(AppShell)))
        .go(AppRoutes.subscription);
    await tester.pumpAndSettle();
    expect(harness.subscriptionCubit.state.plan, isNotNull);

    harness.auth.authStates.add(null);
    await tester.pumpAndSettle();

    expect(harness.subscriptionCubit.state.plan, isNull);
  });
}
