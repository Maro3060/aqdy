import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/core/network/api_client.dart';
import 'package:aqdy/features/subscription/data/datasources/subscription_data_source.dart';
import 'package:aqdy/features/subscription/domain/entities/subscription_plan.dart';

/// [SubscriptionDataSource] on the real `GET/PUT /v1/me/plan`
/// (docs/api-contract.md).
class ApiSubscriptionDataSource implements SubscriptionDataSource {
  const ApiSubscriptionDataSource(this._api);

  static const _path = '/v1/me';

  final ApiClient _api;

  @override
  Future<SubscriptionPlan> getPlan() async => _toPlan(await _api.get(_path));

  @override
  Future<SubscriptionPlan> upgradePlan(String plan) async =>
      _toPlan(await _api.put('/v1/me/plan', data: {'plan': plan}));

  static SubscriptionPlan _toPlan(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const ServerException('invalid_response');
    }
    final usage = json['usage'];
    if (usage is! Map<String, dynamic>) {
      throw const ServerException('invalid_response');
    }
    return SubscriptionPlan(
      uid: json['uid'] as String? ?? '',
      email: json['email'] as String? ?? '',
      plan: json['plan'] == 'pro' ? PlanTier.pro : PlanTier.standard,
      usage: Usage(
        period: usage['period'] as String? ?? '',
        scans: usage['scans'] as int? ?? 0,
        scansLimit: usage['scans_limit'] as int?,
        exports: usage['exports'] as int? ?? 0,
        exportsLimit: usage['exports_limit'] as int?,
      ),
    );
  }
}
