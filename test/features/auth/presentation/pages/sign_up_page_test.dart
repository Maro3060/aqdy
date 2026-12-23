import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/core/theme/app_theme.dart';
import 'package:aqdy/features/auth/domain/auth_failure.dart';
import 'package:aqdy/features/auth/domain/entities/profile.dart';
import 'package:aqdy/features/auth/domain/entities/sign_in_outcome.dart';
import 'package:aqdy/features/auth/domain/usecases/sign_in.dart';
import 'package:aqdy/features/auth/presentation/cubit/sign_up_cubit.dart';
import 'package:aqdy/features/auth/presentation/pages/sign_up_page.dart';
import 'package:aqdy/features/auth/presentation/widgets/auth_form_layout.dart';
import 'package:aqdy/shared/widgets/app_header.dart';
import 'package:aqdy/shared/widgets/app_primary_button.dart';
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

    expect(find.byType(AppHeader), findsOneWidget);
    expect(find.text('Create account'), findsNWidgets(2));
    for (final label in ['Full name', 'Age', 'Email', 'Password']) {
      final field = fieldWithLabel(label);
      expect(field, findsOneWidget, reason: label);
      expect(
        find.ancestor(of: field, matching: find.byType(AuthCard)),
        findsOneWidget,
        reason: '$label is in the card',
      );
    }
    expect(find.text('Male'), findsOneWidget);
    expect(find.text('Female'), findsOneWidget);
    expect(find.widgetWithText(AppPrimaryButton, 'Create account'), findsOne);
    expect(find.text('Sign up with Google'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
  });

  testWidgets('the system back button returns to login', (tester) async {
    await pump(tester);

    expect(await tester.binding.handlePopRoute(), isTrue);

    expect(loginTaps, 1);
  });

  testWidgets('the log-in link is drawn in the primary color', (tester) async {
    await pump(tester);

    expect(
      textColor(tester, 'Log in'),
      AppTheme.light(const Locale('en')).colorScheme.primary,
    );
  });

  testWidgets('age and gender sit side by side', (tester) async {
    await pump(tester);

    final age = tester.getCenter(fieldWithLabel('Age'));
    final male = tester.getCenter(find.text('Male'));
    expect(male.dx, greaterThan(age.dx));
    expect((male.dy - age.dy).abs(), lessThan(40));
  });

  testWidgets('the gender choices share one row as tall as the age field', (
    tester,
  ) async {
    await pump(tester);

    final age = tester.getRect(fieldWithLabel('Age'));
    for (final label in ['Male', 'Female']) {
      final choice = tester.getRect(
        find
            .ancestor(of: find.text(label), matching: find.byType(InkWell))
            .first,
      );
      expect(choice.height, age.height, reason: label);
      expect(choice.center.dy, age.center.dy, reason: label);
    }
  });

  testWidgets('a gender choice reports its selected state', (tester) async {
    await pump(tester);

    await tapVisible(tester, find.text('Female'));

    expect(
      tester.getSemantics(find.text('Female')),
      matchesSemantics(
        label: 'Female',
        isButton: true,
        hasSelectedState: true,
        isSelected: true,
        isInMutuallyExclusiveGroup: true,
        hasTapAction: true,
        isFocusable: true,
        hasFocusAction: true,
      ),
    );
  });

  testWidgets('an empty form shows the field errors', (tester) async {
    await pump(tester);

    await tapVisible(
      tester,
      find.widgetWithText(AppPrimaryButton, 'Create account'),
    );

    expect(find.text('This field is required'), findsNWidgets(4));
    expect(find.text('Choose your gender'), findsOneWidget);
    expect(auth.calls, isEmpty);
  });

  testWidgets('a full form creates the account and saves the profile', (
    tester,
  ) async {
    await pump(tester);

    await fillForm(tester, gender: 'Female');
    await tapVisible(
      tester,
      find.widgetWithText(AppPrimaryButton, 'Create account'),
    );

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
    await tapVisible(
      tester,
      find.widgetWithText(AppPrimaryButton, 'Create account'),
    );

    expect(find.text('An account already uses this email'), findsOneWidget);
  });

  testWidgets('the login link asks to switch screens', (tester) async {
    await pump(tester);

    await tapVisible(tester, find.text('Log in'));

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
    await tapVisible(
      tester,
      find.widgetWithText(AppPrimaryButton, 'إنشاء الحساب'),
    );

    expect(profiles.updates.single['locale'], 'ar');
  });
}
