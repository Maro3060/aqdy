import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/subscription/domain/entities/subscription_plan.dart';

/// The user's subscription and plan actions used by the subscription screen.
abstract interface class SubscriptionRepository {
  /// `GET /v1/me` — returns the current plan and usage.
  Future<Result<SubscriptionPlan>> getPlan();

  /// `PUT /v1/me/plan` — switches the plan.
  Future<Result<SubscriptionPlan>> upgradePlan(String plan);
}
