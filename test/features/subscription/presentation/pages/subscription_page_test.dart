import 'dart:async';

import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/core/theme/app_brand_colors.dart';
import 'package:aqdy/core/theme/app_theme.dart';
import 'package:aqdy/shared/widgets/app_primary_button.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/subscription_harness.dart';

double _contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final light = la > lb ? la : lb;
  final dark = la > lb ? lb : la;
  return (light + 0.05) / (dark + 0.05);
}

void main() {
  late SubscriptionHarness harness;

  tearDown(() => harness.dispose());

  testWidgets('shows the plan copy and Standard current state in English', (
    tester,
  ) async {
    harness = SubscriptionHarness();
    await harness.pump(tester);

    expect(find.text('Your plan'), findsOneWidget);
    expect(
      find.text('Choose the plan that fits your legal needs.'),
      findsOneWidget,
    );
    expect(find.text('Pro'), findsOneWidget);
    expect(find.text('Standard'), findsOneWidget);
    expect(
      find.text(
        'Unlimited scans, deep exploitation & legal loophole analysis, '
        'priority processing, unlimited flattened PDF exports, and advanced '
        'contract reminders',
      ),
      findsOneWidget,
    );
    expect(find.text('Unlimited contract scans'), findsOneWidget);
    expect(find.text('Priority processing'), findsOneWidget);
    expect(find.text('Advanced contract reminders'), findsOneWidget);
    expect(
      find.text(
        'Basic contract scans, standard AI speed, limited PDF exports per '
        'month',
      ),
      findsOneWidget,
    );
    expect(find.text('Basic contract scans'), findsOneWidget);
    expect(find.text('Current plan'), findsOneWidget);
    expect(find.text('Most popular'), findsOneWidget);
    expect(find.text('Upgrade to Pro'), findsOneWidget);
    expect(find.text('Switch to Standard'), findsNothing);
    expect(find.text('Active'), findsNothing);
    expect(
      find.widgetWithText(AppPrimaryButton, 'Upgrade to Pro'),
      findsOneWidget,
    );
  });

  testWidgets('renders translated Arabic copy and the corrected hero title', (
    tester,
  ) async {
    harness = SubscriptionHarness(language: 'ar');
    await harness.pump(tester);

    expect(find.text('خطتك'), findsOneWidget);
    expect(find.text('خطةك'), findsNothing);
    expect(find.text('فحوصات غير محدودة للعقود'), findsOneWidget);
    expect(find.text('الخطة الحالية'), findsOneWidget);
    expect(find.text('الترقية إلى محترف'), findsOneWidget);
    expect(find.text('Unlimited contract scans'), findsNothing);
    expect(
      Directionality.of(tester.element(find.text('خطتك'))),
      TextDirection.rtl,
    );
  });

  testWidgets(
    'Pro current state keeps Most popular and shows outlined switch',
    (tester) async {
      harness = SubscriptionHarness(pro: true);
      await harness.pump(tester);

      expect(find.text('Most popular'), findsOneWidget);
      expect(find.text('Current plan'), findsOneWidget);
      expect(find.text('Switch to Standard'), findsOneWidget);
      expect(find.text('Upgrade to Pro'), findsNothing);

      final switchButton = find.ancestor(
        of: find.text('Switch to Standard'),
        matching: find.byType(OutlinedButton),
      );
      expect(switchButton, findsOneWidget);
    },
  );

  testWidgets('busy disables the CTA and a double tap sends one upgrade', (
    tester,
  ) async {
    harness = SubscriptionHarness();
    final gate = harness.source.updateGate = Completer<void>();
    await harness.pump(tester);

    final upgrade = find.byType(AppPrimaryButton);
    await tester.tap(upgrade);
    await tester.pump();
    await tester.tap(upgrade, warnIfMissed: false);
    await tester.pump();

    expect(
      harness.source.calls.where((call) => call.startsWith('upgradePlan')),
      ['upgradePlan:pro'],
    );
    final button = tester.widget<AppPrimaryButton>(upgrade);
    expect(button.onPressed, isNull);

    gate.complete();
    await tester.pumpAndSettle();

    expect(harness.planChangedTaps, 1);
    expect(find.text('Switch to Standard'), findsOneWidget);
    expect(find.text('Something went wrong. Try again'), findsNothing);
    expect(
      find.text('No connection. Check your internet and try again'),
      findsNothing,
    );
  });

  testWidgets('upgrade failure shows one localized snackbar and no callback', (
    tester,
  ) async {
    harness = SubscriptionHarness();
    harness.source.updateError = const NetworkException('offline');
    await harness.pump(tester);

    await tester.tap(find.byType(AppPrimaryButton));
    await tester.pumpAndSettle();

    expect(
      find.text('No connection. Check your internet and try again'),
      findsOneWidget,
    );
    expect(harness.planChangedTaps, 0);
    expect(find.text('Something went wrong. Try again'), findsNothing);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('leaving before the upgrade finishes still calls onPlanChanged', (
    tester,
  ) async {
    harness = SubscriptionHarness();
    final gate = harness.source.updateGate = Completer<void>();
    await harness.pump(tester);

    await tester.tap(find.byType(AppPrimaryButton));
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    gate.complete();
    await tester.pumpAndSettle();

    expect(harness.planChangedTaps, 1);
    expect(harness.cubit.state.plan?.isPro, isTrue);
  });

  testWidgets('reopening mid-upgrade waits and then shows the upgraded plan', (
    tester,
  ) async {
    harness = SubscriptionHarness();
    final gate = harness.source.updateGate = Completer<void>();
    await harness.pump(tester);

    await tester.tap(find.byType(AppPrimaryButton));
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    await harness.pump(tester);
    expect(harness.source.calls, ['getPlan', 'upgradePlan:pro']);
    expect(find.text('Upgrade to Pro'), findsOneWidget);
    expect(find.text('Switch to Standard'), findsNothing);

    gate.complete();
    await tester.pumpAndSettle();

    expect(harness.source.calls, ['getPlan', 'upgradePlan:pro', 'getPlan']);
    expect(find.text('Switch to Standard'), findsOneWidget);
    expect(find.text('Current plan'), findsOneWidget);
    expect(harness.planChangedTaps, 1);
  });

  testWidgets('a failed upgrade while away shows its error on reopen', (
    tester,
  ) async {
    harness = SubscriptionHarness();
    final gate = harness.source.updateGate = Completer<void>();
    harness.source.updateError = const NetworkException('offline');
    await harness.pump(tester);

    await tester.tap(find.byType(AppPrimaryButton));
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    gate.complete();
    await tester.pumpAndSettle();
    await harness.pump(tester);

    expect(
      find.text('No connection. Check your internet and try again'),
      findsOneWidget,
    );
    expect(harness.planChangedTaps, 0);
    expect(harness.cubit.state.plan?.isPro, isFalse);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('reopening after a saved dropped upgrade clears the old error', (
    tester,
  ) async {
    harness = SubscriptionHarness();
    await harness.pump(tester);

    final gate = harness.source.updateGate = Completer<void>();
    harness.source
      ..updateError = const NetworkException('connection reset')
      ..getError = const NetworkException('offline')
      ..persistUpdateBeforeError = true;

    await tester.tap(find.byType(AppPrimaryButton));
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    gate.complete();
    await tester.pumpAndSettle();
    expect(harness.cubit.state.actionError, isNotNull);
    expect(harness.cubit.state.plan?.isPro, isFalse);

    harness.source
      ..updateError = null
      ..getError = null;
    await harness.pump(tester);

    expect(find.text('Switch to Standard'), findsOneWidget);
    expect(
      find.text('No connection. Check your internet and try again'),
      findsNothing,
    );
    expect(harness.cubit.state.actionError, isNull);
  });

  testWidgets('a dropped upgrade response reconciles to the saved Pro plan', (
    tester,
  ) async {
    harness = SubscriptionHarness();
    harness.source
      ..updateError = const NetworkException('connection reset')
      ..persistUpdateBeforeError = true;
    await harness.pump(tester);

    await tester.tap(find.byType(AppPrimaryButton));
    await tester.pumpAndSettle();

    expect(find.text('Switch to Standard'), findsOneWidget);
    expect(harness.planChangedTaps, 1);
    expect(
      find.text('No connection. Check your internet and try again'),
      findsNothing,
    );
  });

  testWidgets('dark mode Most popular badge uses brand gradient contrast', (
    tester,
  ) async {
    harness = SubscriptionHarness(theme: AppTheme.dark(const Locale('en')));
    await harness.pump(tester);

    final brand = AppBrandColors.brand;
    final badgeText = tester.widget<Text>(find.text('Most popular'));
    expect(badgeText.style?.color, brand.onGradient);

    final containers = tester.widgetList<Container>(
      find.ancestor(
        of: find.text('Most popular'),
        matching: find.byType(Container),
      ),
    );
    final badge = containers.firstWhere((container) {
      final decoration = container.decoration;
      return decoration is BoxDecoration && decoration.gradient != null;
    });
    final gradient =
        (badge.decoration! as BoxDecoration).gradient! as LinearGradient;
    expect(gradient.colors, [brand.gradientStart, brand.gradientEnd]);
    expect(
      _contrastRatio(brand.onGradient, brand.gradientStart),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrastRatio(brand.onGradient, brand.gradientEnd),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets('load failure shows retry and retry loads the plan', (
    tester,
  ) async {
    harness = SubscriptionHarness();
    harness.source.getError = const NetworkException('offline');
    await harness.pump(tester);

    expect(
      find.text('No connection. Check your internet and try again'),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsOneWidget);

    harness.source.getError = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Upgrade to Pro'), findsOneWidget);
  });
}
