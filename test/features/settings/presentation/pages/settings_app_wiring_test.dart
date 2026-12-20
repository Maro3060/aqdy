import 'package:aqdy/app.dart';
import 'package:aqdy/core/di/injection.dart';
import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/core/theme/theme_mode_cubit.dart';
import 'package:aqdy/features/auth/auth_session.dart';
import 'package:aqdy/features/auth/domain/usecases/sign_in.dart';
import 'package:aqdy/features/auth/presentation/cubit/login_cubit.dart';
import 'package:aqdy/features/auth/presentation/cubit/password_reset_cubit.dart';
import 'package:aqdy/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:aqdy/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:aqdy/features/settings/presentation/cubit/settings_state.dart';
import 'package:aqdy/features/settings/presentation/pages/settings_page.dart';
import 'package:aqdy/features/settings/presentation/widgets/settings_header_avatar.dart';
import 'package:aqdy/features/settings/presentation/widgets/settings_profile_footer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/fake_feature_dependencies.dart';
import '../../../../helpers/memory_preferences_store.dart';
import '../../../auth/helpers/fakes.dart';
import '../../helpers/fakes.dart';

class _AppHarness {
  _AppHarness({bool signedIn = true}) {
    auth = FakeAuthRepository()..currentUser = signedIn ? testUser : null;
    authSession = AuthSession(auth);
    source = FakeSettingsDataSource();
    account = FakeAccountAuth();
    settingsCubit = SettingsCubit(
      SettingsRepositoryImpl(source, account, const FailureMapper()),
    );
  }

  final prefs = MemoryPreferencesStore();
  late final LocaleCubit localeCubit = LocaleCubit(prefs);
  late final ThemeModeCubit themeCubit = ThemeModeCubit(prefs);
  late final FakeAuthRepository auth;
  late final AuthSession authSession;
  late final FakeSettingsDataSource source;
  late final FakeAccountAuth account;
  late final SettingsCubit settingsCubit;

  Future<void> pump(WidgetTester tester, {bool withSettings = true}) async {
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
        settingsCubit: withSettings ? settingsCubit : null,
      ),
    );
    await tester.pumpAndSettle();
  }

  void dispose() {
    authSession.dispose();
    localeCubit.close();
    themeCubit.close();
    settingsCubit.close();
  }
}

void main() {
  tearDown(() => getIt.reset());

  testWidgets('App follows ThemeModeCubit', (tester) async {
    final harness = _AppHarness();
    addTearDown(harness.dispose);
    await harness.pump(tester, withSettings: false);

    MaterialApp materialApp() =>
        tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialApp().themeMode, ThemeMode.system);

    await harness.themeCubit.setMode(ThemeMode.dark);
    await tester.pumpAndSettle();
    expect(materialApp().themeMode, ThemeMode.dark);

    await harness.themeCubit.setMode(ThemeMode.light);
    await tester.pumpAndSettle();
    expect(materialApp().themeMode, ThemeMode.light);
  });

  testWidgets('App shows the drawer profile footer and opens settings', (
    tester,
  ) async {
    final harness = _AppHarness();
    addTearDown(harness.dispose);
    await harness.pump(tester);

    expect(find.byType(SettingsHeaderAvatar), findsOneWidget);
    expect(find.text('SA'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();

    final footer = find.byType(SettingsProfileFooter);
    expect(footer, findsOneWidget);
    expect(find.text('Sarah Al-Mansoor'), findsOneWidget);
    expect(find.text('Standard'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: footer,
        matching: find.byIcon(Icons.settings_outlined),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SettingsPage), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Appearance'), findsOneWidget);
    expect(
      tester.state<ScaffoldState>(find.byType(Scaffold)).isDrawerOpen,
      isFalse,
    );
  });

  testWidgets('App drawer settings item opens settings and closes the drawer', (
    tester,
  ) async {
    final harness = _AppHarness();
    addTearDown(harness.dispose);
    await harness.pump(tester);

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(Drawer), matching: find.text('Settings')),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SettingsPage), findsOneWidget);
    expect(
      tester.state<ScaffoldState>(find.byType(Scaffold)).isDrawerOpen,
      isFalse,
    );
  });

  testWidgets('App loads settings on sign-in and clears them on sign-out', (
    tester,
  ) async {
    final harness = _AppHarness(signedIn: false);
    addTearDown(harness.dispose);
    await harness.pump(tester);

    expect(harness.source.calls, isEmpty);
    expect(harness.settingsCubit.state, const SettingsState());

    harness.auth.authStates.add(testUser);
    await tester.pumpAndSettle();
    expect(harness.source.calls, ['getMe']);
    expect(harness.settingsCubit.state.profile, isNotNull);

    harness.auth.authStates.add(null);
    await tester.pumpAndSettle();
    expect(harness.settingsCubit.state, const SettingsState());

    harness.auth.authStates.add(testUser);
    await tester.pumpAndSettle();
    expect(harness.source.calls, ['getMe', 'getMe']);
  });

  testWidgets('App header avatar opens settings', (tester) async {
    final harness = _AppHarness();
    addTearDown(harness.dispose);
    await harness.pump(tester);

    await tester.tap(find.byType(SettingsHeaderAvatar));
    await tester.pumpAndSettle();

    expect(find.byType(SettingsPage), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });
}
