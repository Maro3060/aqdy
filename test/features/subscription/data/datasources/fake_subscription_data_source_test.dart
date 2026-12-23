import 'package:aqdy/features/subscription/data/datasources/fake_subscription_data_source.dart';
import 'package:aqdy/features/subscription/domain/entities/subscription_plan.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('returns a complete sample plan by default', () async {
    final source = FakeSubscriptionDataSource();

    final plan = await source.getPlan();

    expect(plan.uid, isNotEmpty);
    expect(plan.email, contains('@'));
    expect(plan.plan, PlanTier.standard);
    expect(plan.usage.scansLimit, isNotNull);
    expect(plan.usage.exportsLimit, isNotNull);
  });

  test('upgradePlan changes and keeps the plan', () async {
    final source = FakeSubscriptionDataSource();

    final updated = await source.upgradePlan('pro');

    expect(updated.plan, PlanTier.pro);
    expect((await source.getPlan()).plan, PlanTier.pro);
  });

  test('upgradePlan switches back to standard', () async {
    final source = FakeSubscriptionDataSource();

    await source.upgradePlan('pro');
    final switched = await source.upgradePlan('standard');

    expect(switched.plan, PlanTier.standard);
  });
}
