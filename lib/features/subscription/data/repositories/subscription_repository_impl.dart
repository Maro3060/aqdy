import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/core/error/failures.dart';
import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/subscription/data/datasources/subscription_data_source.dart';
import 'package:aqdy/features/subscription/domain/entities/subscription_plan.dart';
import 'package:aqdy/features/subscription/domain/repositories/subscription_repository.dart';
import 'package:aqdy/features/subscription/domain/subscription_failure.dart';

class SubscriptionRepositoryImpl implements SubscriptionRepository {
  const SubscriptionRepositoryImpl(this._source, this._mapper);

  final SubscriptionDataSource _source;
  final FailureMapper _mapper;

  @override
  Future<Result<SubscriptionPlan>> getPlan() => _guard(_source.getPlan);

  @override
  Future<Result<SubscriptionPlan>> upgradePlan(String plan) =>
      _guard(() => _source.upgradePlan(plan));

  Future<Result<T>> _guard<T>(Future<T> Function() call) async {
    try {
      return Result.success(await call());
    } catch (e) {
      final mapped = _mapper.map(e);
      return Result.failure(
        SubscriptionFailure(
          subscriptionErrorCodeOf(mapped),
          statusCode: mapped is ServerFailure ? mapped.statusCode : null,
        ),
      );
    }
  }
}
