import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/features/subscription/data/datasources/subscription_data_source.dart';
import 'package:aqdy/features/subscription/domain/entities/subscription_plan.dart';

/// In-memory stand-in for `/v1/me/plan`, used when the app has no BASE_URL
/// (frontend-only work). Plan is lost on restart.
class FakeSubscriptionDataSource implements SubscriptionDataSource {
  FakeSubscriptionDataSource({SubscriptionPlan? initialPlan})
    : _plan = initialPlan ?? defaultPlan;

  /// A made-up plan for the preview and tests.
  static const defaultPlan = SubscriptionPlan(
    uid: 'fake-uid',
    email: 'sarah.mansoor@legalhub.ae',
    plan: PlanTier.standard,
    usage: Usage(
      period: '2026-12',
      scans: 3,
      scansLimit: 10,
      exports: 1,
      exportsLimit: 5,
    ),
  );

  SubscriptionPlan? _plan;

  @override
  Future<SubscriptionPlan> getPlan() async {
    final plan = _plan;
    if (plan == null) {
      throw const ServerException('not_found', statusCode: 404);
    }
    return plan;
  }

  @override
  Future<SubscriptionPlan> upgradePlan(String plan) async {
    final current = _plan;
    if (current == null) {
      throw const ServerException('not_found', statusCode: 404);
    }
    final newPlan = plan == 'pro' ? PlanTier.pro : PlanTier.standard;
    return _plan = current.copyWith(plan: newPlan);
  }
}
