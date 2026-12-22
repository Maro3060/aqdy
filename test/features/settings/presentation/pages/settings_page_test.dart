import 'dart:async';

import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/features/settings/domain/entities/settings_profile.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/settings_harness.dart';

const _proProfile = SettingsProfile(
  uid: 'uid-pro',
  email: 'sarah@example.com',
  fullName: 'Sarah Al-Mansoor',
  locale: 'en',
  plan: PlanTier.pro,
  usage: Usage(period: '2026-12', scans: 42, exports: 9),
);

void main() {
  late SettingsHarness harness;

  tearDown(() => harness.dispose());

  testWidgets('shows profile, sections, plan usage and version', (
    tester,
  ) async {
    harness = SettingsHarness();
    await harness.pump(tester);

    expect(find.text('SA'), findsOneWidget);
    expect(find.text('Sarah Al-Mansoor'), findsOneWidget);
    expect(find.text('sarah@example.com'), findsOneWidget);
    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Plan'), findsOneWidget);
    expect(find.text('Standard'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('Scans'), findsOneWidget);
    expect(find.text('3 / 10'), findsOneWidget);
    expect(find.text('Exports'), findsOneWidget);
    expect(find.text('1 / 5'), findsOneWidget);
    expect(find.text('Payment Methods'), findsOneWidget);
    expect(find.text('Add payment method'), findsOneWidget);
    expect(find.text('Delete account'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
    expect(find.text('Version 1.0.0'), findsOneWidget);

    final bars = tester
        .widgetList<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator),
        )
        .toList();
    expect(bars.map((bar) => bar.value), [0.3, 0.2]);
  });

  testWidgets('Pro plan shows Unlimited on both usage bars', (tester) async {
    harness = SettingsHarness(initialProfile: _proProfile);
    await harness.pump(tester);

    expect(find.text('Pro'), findsOneWidget);
    expect(find.text('Unlimited'), findsNWidgets(2));
    expect(find.text('42 / 10'), findsNothing);
  });

  testWidgets('appearance segmented button switches and saves the theme mode', (
    tester,
  ) async {
    harness = SettingsHarness();
    await harness.pump(tester);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(harness.themeCubit.state, ThemeMode.dark);

    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(harness.themeCubit.state, ThemeMode.light);

    await tester.tap(find.text('System'));
    await tester.pumpAndSettle();
    expect(harness.themeCubit.state, ThemeMode.system);
  });

  testWidgets('theme labels stay on one line at 360 dp', (tester) async {
    harness = SettingsHarness();
    await harness.pump(tester);
    const labels = ['System', 'Light', 'Dark'];
    final wideHeights = {
      for (final label in labels)
        label: tester.getSize(find.text(label)).height,
    };

    tester.view.physicalSize = const Size(360, 2000);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    for (final label in labels) {
      expect(
        tester.getSize(find.text(label)).height,
        wideHeights[label],
        reason: '$label must not wrap at 360 dp',
      );
    }
  });

  testWidgets('Arabic plan counter keeps the LTR used / limit order', (
    tester,
  ) async {
    harness = SettingsHarness(
      language: 'ar',
      initialProfile: const SettingsProfile(
        uid: 'uid-ar',
        email: 'sarah@example.com',
        fullName: 'سارة المنصور',
        locale: 'ar',
        plan: PlanTier.standard,
        usage: Usage(
          period: '2026-12',
          scans: 1,
          scansLimit: 10,
          exports: 0,
          exportsLimit: 5,
        ),
      ),
    );
    await harness.pump(tester);

    expect(
      tester.widget<Text>(find.text('1 / 10')).textDirection,
      TextDirection.ltr,
    );
    expect(
      tester.widget<Text>(find.text('0 / 5')).textDirection,
      TextDirection.ltr,
    );
  });

  testWidgets('Arabic Unlimited stays RTL', (tester) async {
    harness = SettingsHarness(language: 'ar', initialProfile: _proProfile);
    await harness.pump(tester);

    final unlimited = tester.widget<Text>(find.text('غير محدود').first);
    expect(unlimited.textDirection, isNot(TextDirection.ltr));
  });

  testWidgets('language choice updates the locale and sends PUT /v1/me', (
    tester,
  ) async {
    harness = SettingsHarness();
    await harness.pump(tester);

    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();

    expect(harness.localeCubit.state, const Locale('ar'));
    expect(harness.source.calls, ['getMe', 'updateLocale:ar']);
    expect(find.text('المظهر'), findsOneWidget);
    expect(find.text('قياسي'), findsOneWidget);
    expect(find.text('طرق الدفع'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('المظهر'))),
      TextDirection.rtl,
    );

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(harness.localeCubit.state, const Locale('en'));
    expect(harness.source.calls, [
      'getMe',
      'updateLocale:ar',
      'updateLocale:en',
    ]);
    expect(find.text('Appearance'), findsOneWidget);
  });

  testWidgets('language still switches when PUT /v1/me fails', (tester) async {
    harness = SettingsHarness();
    await harness.pump(tester);
    final gate = Completer<void>();
    harness.source
      ..updateGate = gate
      ..updateError = const NetworkException('offline');

    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();

    expect(harness.localeCubit.state, const Locale('ar'));
    expect(harness.source.calls, ['getMe', 'updateLocale:ar']);
    expect(find.text('المظهر'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('المظهر'))),
      TextDirection.rtl,
    );
    expect(harness.cubit.state.isBusy, isTrue);

    gate.complete();
    await tester.pumpAndSettle();

    expect(
      find.text('لا يوجد اتصال. تحقق من الإنترنت وحاول مرة أخرى'),
      findsOneWidget,
    );
    expect(harness.cubit.state.actionError, isNull);
    expect(harness.localeCubit.state, const Locale('ar'));
  });

  testWidgets('language switches before the PUT /v1/me save finishes', (
    tester,
  ) async {
    harness = SettingsHarness();
    await harness.pump(tester);
    final gate = Completer<void>();
    harness.source.updateGate = gate;

    await tester.tap(find.text('العربية'));
    await tester.pump();
    await tester.pump();

    expect(harness.localeCubit.state, const Locale('ar'));
    expect(harness.source.calls, ['getMe', 'updateLocale:ar']);
    expect(find.text('المظهر'), findsOneWidget);

    harness.source.updateGate = null;
    gate.complete();
    await tester.pumpAndSettle();

    expect(harness.cubit.state.busyAction, isNull);
    expect(harness.cubit.state.actionError, isNull);
    expect(harness.localeCubit.state, const Locale('ar'));
  });

  testWidgets('Manage plan calls its navigation callback', (tester) async {
    harness = SettingsHarness();
    await harness.pump(tester);

    await tester.tap(find.text('Manage plan'));
    await tester.pumpAndSettle();

    expect(harness.managePlanTaps, 1);
  });

  testWidgets('account switcher shows the current account and signs out', (
    tester,
  ) async {
    harness = SettingsHarness();
    await harness.pump(tester);

    await tester.tap(find.byTooltip('Switch account'));
    await tester.pumpAndSettle();

    expect(find.text('Switch account'), findsOneWidget);
    expect(find.text('Current account'), findsOneWidget);
    expect(find.text('Sarah Al-Mansoor'), findsNWidgets(2));
    expect(
      find.text('To use another account, sign out first and sign in again.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Sign out and switch'));
    await tester.pumpAndSettle();

    expect(harness.account.calls, ['signOut']);
    expect(find.text('Current account'), findsNothing);
    expect(harness.source.calls, ['getMe']);
  });

  testWidgets('payment modal shows wallets and fields, and sends nothing', (
    tester,
  ) async {
    harness = SettingsHarness();
    await harness.pump(tester);

    await tester.tap(find.text('Add payment method'));
    await tester.pumpAndSettle();

    expect(find.text('PayPal'), findsOneWidget);
    expect(find.text('Google Pay'), findsOneWidget);
    expect(find.text('Or pay with card'), findsOneWidget);
    expect(find.text('Cardholder name'), findsOneWidget);
    expect(find.text('Card number'), findsOneWidget);
    expect(find.text('Expiry'), findsOneWidget);
    expect(find.text('CVV'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(4));

    await tester.enterText(find.byType(TextField).first, 'SARAH AL-MANSOOR');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('PayPal'), findsNothing);

    await tester.tap(find.text('Add payment method'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('PayPal'), findsNothing);

    expect(harness.source.calls, ['getMe']);
    expect(harness.account.calls, isEmpty);
  });

  testWidgets('delete account asks for confirmation and calls both deletes', (
    tester,
  ) async {
    harness = SettingsHarness();
    await harness.pump(tester);

    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    expect(find.text('Delete account?'), findsOneWidget);
    expect(
      find.text(
        'This permanently deletes your chats, analyses, reminders and account. This cannot be undone.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(harness.source.calls, ['getMe']);
    expect(harness.account.calls, isEmpty);

    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(harness.source.calls, ['getMe', 'deleteMe']);
    expect(harness.account.calls, ['isSignedInRecently', 'deleteAccount']);
    expect(find.text('Delete account?'), findsNothing);
  });

  testWidgets('delete account shows the reauth error and keeps the profile', (
    tester,
  ) async {
    harness = SettingsHarness();
    harness.account.deleteError = FirebaseAuthException(
      code: 'requires-recent-login',
      message: 'login again',
    );
    await harness.pump(tester);

    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(
      find.text('Please sign in again before deleting your account'),
      findsOneWidget,
    );
    expect(find.text('Sarah Al-Mansoor'), findsOneWidget);
    expect(harness.cubit.state.actionError, isNull);
  });

  testWidgets('sign out calls the account sign-out without a server request', (
    tester,
  ) async {
    harness = SettingsHarness();
    await harness.pump(tester);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    expect(harness.account.calls, ['signOut']);
    expect(harness.source.calls, ['getMe']);
  });

  testWidgets('load failure shows the error and Try again reloads', (
    tester,
  ) async {
    harness = SettingsHarness();
    harness.source.getError = const NetworkException('offline');
    await harness.pump(tester);

    expect(find.text('Could not load your profile'), findsOneWidget);
    expect(
      find.text('No connection. Check your internet and try again'),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsOneWidget);

    harness.source.getError = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Sarah Al-Mansoor'), findsOneWidget);
    expect(harness.source.calls, ['getMe', 'getMe']);
  });

  testWidgets('action failure shows a localized snackbar message', (
    tester,
  ) async {
    harness = SettingsHarness(language: 'ar');
    harness.account.signOutError = const NetworkException('offline');
    await harness.pump(tester);

    await tester.tap(find.text('تسجيل الخروج'));
    await tester.pumpAndSettle();

    expect(
      find.text('لا يوجد اتصال. تحقق من الإنترنت وحاول مرة أخرى'),
      findsOneWidget,
    );
    expect(harness.cubit.state.actionError, isNull);
  });
}
