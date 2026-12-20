import 'package:aqdy/features/subscription/domain/entities/subscription_plan.dart';

/// `GET/PUT /v1/me/plan`. Throws core exceptions (`ServerException`, ...).
abstract interface class SubscriptionDataSource {
  /// `GET /v1/me` — returns the current plan and usage.
  Future<SubscriptionPlan> getPlan();

  /// `PUT /v1/me/plan` — switches the plan and returns the updated profile.
  Future<SubscriptionPlan> upgradePlan(String plan);
}
