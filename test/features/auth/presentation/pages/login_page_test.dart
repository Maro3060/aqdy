import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/core/theme/app_theme.dart';
import 'package:aqdy/features/auth/domain/auth_failure.dart';
import 'package:aqdy/features/auth/domain/entities/sign_in_outcome.dart';
import 'package:aqdy/features/auth/domain/usecases/sign_in.dart';
import 'package:aqdy/features/auth/presentation/cubit/login_cubit.dart';
import 'package:aqdy/features/auth/presentation/cubit/password_reset_cubit.dart';
import 'package:aqdy/features/auth/presentation/pages/login_page.dart';
import 'package:aqdy/shared/widgets/app_header.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_page.dart';

void main() {
  late FakeAuthRepository auth;
  late FakeProfileRepository profiles;
  late List<SignInOutcome> outcomes;
  late int signUpTaps;

  setUp(() {
    auth = FakeAuthRepository();
    profiles = FakeProfileRepository();
    outcomes = [];
    signUpTaps = 0;
  });

  Future<void> pump(WidgetTester tester, {String language = 'en'}) => pumpPage(
    tester,
    MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => LoginCubit(SignIn(auth, profiles))),
        BlocProvider(create: (_) => PasswordResetCubit(auth)),
      ],
      child: LoginPage(
        onSignedIn: outcomes.add,
        onGoToSignUp: () => signUpTaps++,
      ),
    ),
    language: language,
  );

  testWidgets('shows the form, Google button and sign-up link', (tester) async {
    await pump(tester);

    expect(find.byType(AppHeader), findsOneWidget);
    expect(find.text('عقدي للذكاء القانوني'), findsNothing);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('OR CONTINUE WITH'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);
    expect(fieldWithLabel('Email'), findsOneWidget);
    expect(fieldWithLabel('Password'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Sign up'), findsOneWidget);
  });

  for (final language in ['en', 'ar']) {
    testWidgets('fits a 360x700 phone screen without scrolling ($language)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2100);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      await pump(tester, language: language);

      final scroll = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      expect(scroll.position.maxScrollExtent, 0);
    });
  }

  testWidgets('text links are drawn in the primary color', (tester) async {
    await pump(tester);

    final primary = AppTheme.light(const Locale('en')).colorScheme.primary;
    expect(textColor(tester, 'Forgot password?'), primary);
    expect(textColor(tester, 'Sign up'), primary);
  });

  testWidgets('the Google button is a 52 px stadium from the theme', (
    tester,
  ) async {
    await pump(tester);

    final button = find.widgetWithText(OutlinedButton, 'Continue with Google');
    expect(tester.getSize(button).height, 52);
    final shape = tester
        .widget<Material>(
          find.descendant(of: button, matching: find.byType(Material)),
        )
        .shape;
    expect(shape, isA<StadiumBorder>());
  });

  testWidgets('empty fields show required errors', (tester) async {
    await pump(tester);

    await tapVisible(tester, find.text('Log in'));

    expect(find.text('This field is required'), findsNWidgets(2));
    expect(auth.calls, isEmpty);
  });

  testWidgets('valid login reports the outcome', (tester) async {
    await pump(tester);

    await tester.enterText(fieldWithLabel('Email'), 'user@example.com');
    await tester.enterText(fieldWithLabel('Password'), 'secret1');
    await tapVisible(tester, find.text('Log in'));

    expect(auth.calls, ['signIn:user@example.com']);
    expect(outcomes, [const SignInOutcome(AuthDestination.home)]);
  });

  testWidgets('wrong credentials show the error', (tester) async {
    auth.signInResult = const Result.failure(
      AuthFailure(AuthErrorCode.invalidCredentials),
    );
    await pump(tester);

    await tester.enterText(fieldWithLabel('Email'), 'user@example.com');
    await tester.enterText(fieldWithLabel('Password'), 'secret1');
    await tapVisible(tester, find.text('Log in'));

    expect(find.text('Incorrect email or password'), findsOneWidget);
    expect(outcomes, isEmpty);
  });

  testWidgets('the password is hidden until the toggle is tapped', (
    tester,
  ) async {
    await pump(tester);
    TextField password() =>
        tester.widget<TextField>(fieldWithLabel('Password'));

    expect(password().obscureText, isTrue);
    await tapVisible(tester, find.byTooltip('Show password'));
    expect(password().obscureText, isFalse);
    expect(find.byTooltip('Hide password'), findsOneWidget);
  });

  testWidgets('closing the Google sheet shows no error', (tester) async {
    auth.googleResult = const Result.failure(
      AuthFailure(AuthErrorCode.cancelled),
    );
    await pump(tester);

    await tapVisible(tester, find.text('Continue with Google'));

    expect(auth.calls, ['google']);
    expect(find.text('Something went wrong. Try again'), findsNothing);
    expect(outcomes, isEmpty);
  });

  testWidgets('the sign-up link asks to switch screens', (tester) async {
    await pump(tester);

    await tapVisible(tester, find.text('Sign up'));

    expect(signUpTaps, 1);
  });

  group('forgot password', () {
    Finder sheetField() => find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byType(TextField),
    );

    testWidgets('opens a sheet prefilled with the typed email', (tester) async {
      await pump(tester);
      await tester.enterText(fieldWithLabel('Email'), 'user@example.com');

      await tapVisible(tester, find.text('Forgot password?'));

      expect(find.byType(BottomSheet), findsOneWidget);
      expect(
        tester.widget<TextField>(sheetField()).controller!.text,
        'user@example.com',
      );
    });

    testWidgets('sending closes the sheet and confirms', (tester) async {
      await pump(tester);
      await tapVisible(tester, find.text('Forgot password?'));

      await tester.enterText(sheetField(), 'user@example.com');
      await tapVisible(tester, find.text('Send reset link'));

      expect(auth.calls, ['reset:user@example.com']);
      expect(find.byType(BottomSheet), findsNothing);
      expect(
        find.text(
          'If an account uses this email, we sent it a link to reset the '
          'password',
        ),
        findsOneWidget,
      );
    });

    testWidgets('an invalid email stays in the sheet with an error', (
      tester,
    ) async {
      await pump(tester);
      await tapVisible(tester, find.text('Forgot password?'));

      await tester.enterText(sheetField(), 'nope');
      await tapVisible(tester, find.text('Send reset link'));

      expect(auth.calls, isEmpty);
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.text('Enter a valid email address'), findsOneWidget);
    });

    testWidgets('a network error shows in the sheet', (tester) async {
      auth.resetResult = const Result.failure(
        AuthFailure(AuthErrorCode.network),
      );
      await pump(tester);
      await tapVisible(tester, find.text('Forgot password?'));

      await tester.enterText(sheetField(), 'user@example.com');
      await tapVisible(tester, find.text('Send reset link'));

      expect(find.byType(BottomSheet), findsOneWidget);
      expect(
        find.text('No connection. Check your internet and try again'),
        findsOneWidget,
      );
    });
  });

  testWidgets('Arabic is right to left', (tester) async {
    await pump(tester, language: 'ar');

    expect(find.text('مرحبًا بعودتك'), findsOneWidget);
    expect(find.text('المتابعة باستخدام Google'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('مرحبًا بعودتك'))),
      TextDirection.rtl,
    );
  });
}
