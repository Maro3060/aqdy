import 'package:aqdy/app.dart';
import 'package:aqdy/core/di/injection.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/core/theme/app_theme.dart';
import 'package:aqdy/features/auth/auth_session.dart';
import 'package:aqdy/features/auth/domain/usecases/sign_in.dart';
import 'package:aqdy/features/auth/presentation/cubit/login_cubit.dart';
import 'package:aqdy/features/auth/presentation/cubit/password_reset_cubit.dart';
import 'package:aqdy/features/auth/presentation/pages/login_page.dart';
import 'package:aqdy/shared/widgets/app_header.dart';
import 'package:aqdy/shared/widgets/app_shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'features/auth/helpers/fakes.dart';
import 'helpers/fake_feature_dependencies.dart';
import 'helpers/memory_preferences_store.dart';

void main() {
  setUp(() => registerFakeFeatureDependencies(getIt));
  tearDown(() => getIt.reset());

  AuthSession session({bool signedIn = true}) {
    final auth = FakeAuthRepository()..currentUser = signedIn ? testUser : null;
    final session = AuthSession(auth);
    addTearDown(session.dispose);
    return session;
  }

  testWidgets('App starts on the initial route inside the app shell', (
    tester,
  ) async {
    await tester.pumpWidget(
      App(
        localeCubit: LocaleCubit(MemoryPreferencesStore()),
        authSession: session(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppShell), findsOneWidget);
    expect(find.byType(AppHeader), findsOneWidget);

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(find.byType(Drawer), findsOneWidget);
  });

  testWidgets('App follows the LocaleCubit language', (tester) async {
    final localeCubit = LocaleCubit(MemoryPreferencesStore());
    await tester.pumpWidget(
      App(localeCubit: localeCubit, authSession: session()),
    );

    BuildContext context() => tester.element(find.byType(Scaffold).first);
    expect(Localizations.localeOf(context()), const Locale('en'));

    await localeCubit.toggle();
    await tester.pumpAndSettle();

    expect(Localizations.localeOf(context()), const Locale('ar'));
    expect(Directionality.of(context()), TextDirection.rtl);
  });

  testWidgets('App configures both themes and follows the system mode', (
    tester,
  ) async {
    await tester.pumpWidget(
      App(
        localeCubit: LocaleCubit(MemoryPreferencesStore()),
        authSession: session(),
      ),
    );
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.theme, AppTheme.light(const Locale('en')));
    expect(app.darkTheme, AppTheme.dark(const Locale('en')));
    expect(app.themeMode, ThemeMode.system);
  });

  testWidgets('App follows the platform light and dark brightness', (
    tester,
  ) async {
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;

    await tester.pumpWidget(
      App(
        localeCubit: LocaleCubit(MemoryPreferencesStore()),
        authSession: session(),
      ),
    );
    await tester.pumpAndSettle();

    BuildContext context() => tester.element(find.byType(Scaffold).first);
    expect(Theme.of(context()).brightness, Brightness.light);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();

    expect(Theme.of(context()).brightness, Brightness.dark);
  });

  testWidgets('App starts on login when signed out', (tester) async {
    final auth = FakeAuthRepository();
    getIt
      ..registerFactory(() => LoginCubit(SignIn(auth, FakeProfileRepository())))
      ..registerFactory(() => PasswordResetCubit(auth));

    await tester.pumpWidget(
      App(
        localeCubit: LocaleCubit(MemoryPreferencesStore()),
        authSession: session(signedIn: false),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(AppShell), findsNothing);
  });
}
