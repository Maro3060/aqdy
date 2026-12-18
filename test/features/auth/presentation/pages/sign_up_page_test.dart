import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/auth/domain/auth_failure.dart';
import 'package:aqdy/features/auth/domain/entities/profile.dart';
import 'package:aqdy/features/auth/domain/entities/sign_in_outcome.dart';
import 'package:aqdy/features/auth/domain/usecases/sign_in.dart';
import 'package:aqdy/features/auth/presentation/cubit/sign_up_cubit.dart';
import 'package:aqdy/features/auth/presentation/pages/sign_up_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_page.dart';

void main() {
  late FakeAuthRepository auth;
  late FakeProfileRepository profiles;
  late List<SignInOutcome> outcomes;
  late int loginTaps;

  setUp(() {
    auth = FakeAuthRepository();
    profiles = FakeProfileRepository();
    outcomes = [];
    loginTaps = 0;
  });

  Future<void> pump(WidgetTester tester, {String language = 'en'}) => pumpPage(
    tester,
    BlocProvider(
      create: (_) => SignUpCubit(auth, profiles, SignIn(auth, profiles)),
      child: SignUpPage(
        onSignedIn: outcomes.add,
        onGoToLogin: () => loginTaps++,
      ),
    ),
    language: language,
  );

  Future<void> fillForm(WidgetTester tester, {required String gender}) async {
    await tester.enterText(find.byType(TextField).at(0), 'Sara Ali');
    await tester.enterText(find.byType(TextField).at(1), '30');
    await tester.enterText(find.byType(TextField).at(2), 'user@example.com');
    await tester.enterText(find.byType(TextField).at(3), 'secret1');
    await tapVisible(tester, find.text(gender));
  }

  testWidgets('shows every field of the spec', (tester) async {
    await pump(tester);

    expect(find.text('Create your account'), findsOneWidget);
    for (final hint in ['Full name', 'Age', 'Email', 'Password']) {
      expect(fieldWithHint(hint), findsOneWidget, reason: hint);
    }
    expect(find.text('Male'), findsOneWidget);
    expect(find.text('Female'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);
    expect(find.text('Sign up with Google'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
  });

  testWidgets('an empty form shows the field errors', (tester) async {
    await pump(tester);

    await tapVisible(tester, find.text('Create Account'));

    expect(find.text('This field is required'), findsNWidgets(4));
    expect(find.text('Choose your gender'), findsOneWidget);
    expect(auth.calls, isEmpty);
  });

  testWidgets('a full form creates the account and saves the profile', (
    tester,
  ) async {
    await pump(tester);

    await fillForm(tester, gender: 'Female');
    await tapVisible(tester, find.text('Create Account'));

    expect(auth.calls, ['signUp:user@example.com']);
    expect(profiles.updates, [
      {
        'fullName': 'Sara Ali',
        'gender': Gender.female,
        'age': 30,
        'locale': 'en',
      },
    ]);
    expect(outcomes, [const SignInOutcome(AuthDestination.home)]);
  });

  testWidgets('email in use shows the error', (tester) async {
    auth.signUpResult = const Result.failure(
      AuthFailure(AuthErrorCode.emailInUse),
    );
    await pump(tester);

    await fillForm(tester, gender: 'Male');
    await tapVisible(tester, find.text('Create Account'));

    expect(find.text('An account already uses this email'), findsOneWidget);
  });

  testWidgets('the login link asks to switch screens', (tester) async {
    await pump(tester);

    await tapVisible(tester, find.text('Login'));

    expect(loginTaps, 1);
  });

  testWidgets('Arabic is right to left and saves the Arabic locale', (
    tester,
  ) async {
    await pump(tester, language: 'ar');

    expect(
      Directionality.of(tester.element(find.text('أنشئ حسابك'))),
      TextDirection.rtl,
    );
    await fillForm(tester, gender: 'أنثى');
    await tapVisible(tester, find.text('إنشاء الحساب'));

    expect(profiles.updates.single['locale'], 'ar');
  });
}
