import 'package:aqdy/features/auth/domain/entities/profile.dart';
import 'package:aqdy/features/auth/domain/entities/sign_in_outcome.dart';
import 'package:aqdy/features/auth/presentation/cubit/complete_profile_cubit.dart';
import 'package:aqdy/features/auth/presentation/pages/complete_profile_page.dart';
import 'package:aqdy/features/auth/presentation/widgets/auth_form_layout.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_page.dart';

void main() {
  late FakeProfileRepository profiles;
  late List<SignInOutcome> outcomes;

  setUp(() {
    profiles = FakeProfileRepository();
    outcomes = [];
  });

  Future<void> pump(WidgetTester tester, {String language = 'en'}) => pumpPage(
    tester,
    BlocProvider(
      create: (_) => CompleteProfileCubit(profiles),
      child: CompleteProfilePage(initialName: 'Sara Ali', onDone: outcomes.add),
    ),
    language: language,
  );

  testWidgets('prefills the name and asks for gender and age only', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('Complete your profile'), findsOneWidget);
    expect(find.text('Sara Ali'), findsOneWidget);
    expect(fieldWithLabel('Age'), findsOneWidget);
    expect(
      find.ancestor(of: fieldWithLabel('Age'), matching: find.byType(AuthCard)),
      findsOneWidget,
    );
    expect(fieldWithLabel('Email'), findsNothing);
    expect(fieldWithLabel('Password'), findsNothing);
  });

  testWidgets('saves the profile and reports done', (tester) async {
    await pump(tester);

    await tester.enterText(fieldWithLabel('Age'), '30');
    await tapVisible(tester, find.text('Male'));
    await tapVisible(tester, find.text('Continue'));

    expect(profiles.updates, [
      {
        'fullName': 'Sara Ali',
        'gender': Gender.male,
        'age': 30,
        'locale': 'en',
      },
    ]);
    expect(outcomes, [const SignInOutcome(AuthDestination.home)]);
  });

  testWidgets('an out-of-range age is refused', (tester) async {
    await pump(tester);

    await tester.enterText(fieldWithLabel('Age'), '9');
    await tapVisible(tester, find.text('Female'));
    await tapVisible(tester, find.text('Continue'));

    expect(find.text('Enter an age between 13 and 120'), findsOneWidget);
    expect(profiles.updates, isEmpty);
  });

  testWidgets('Arabic is right to left', (tester) async {
    await pump(tester, language: 'ar');

    expect(
      Directionality.of(tester.element(find.text('أكمل ملفك الشخصي'))),
      TextDirection.rtl,
    );
  });
}
