import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/features/subscription/data/repositories/subscription_repository_impl.dart';
import 'package:aqdy/features/subscription/domain/entities/subscription_plan.dart';
import 'package:aqdy/features/subscription/domain/subscription_failure.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakeSubscriptionDataSource source;
  late SubscriptionRepositoryImpl repository;

  setUp(() {
    source = FakeSubscriptionDataSource();
    repository = SubscriptionRepositoryImpl(source, const FailureMapper());
  });

  test('getPlan returns the source plan', () async {
    final result = await repository.getPlan();

    expect(valueOf(result), samplePlan);
    expect(source.calls, ['getPlan']);
  });

  test('getPlan maps network errors', () async {
    source.getError = const NetworkException('offline');

    final result = await repository.getPlan();

    expect(
      failureOf(result),
      const SubscriptionFailure(SubscriptionErrorCode.network),
    );
  });

  test('upgradePlan calls the source and returns the updated plan', () async {
    final result = await repository.upgradePlan('pro');

    expect(source.calls, ['upgradePlan:pro']);
    expect(valueOf(result)?.plan, PlanTier.pro);
  });

  test('upgradePlan failure maps to network error', () async {
    source.updateError = const NetworkException('offline');

    final result = await repository.upgradePlan('pro');

    expect(
      failureOf(result),
      const SubscriptionFailure(SubscriptionErrorCode.network),
    );
  });

  test('upgradePlan maps unknown errors', () async {
    source.updateError = StateError('boom');

    final result = await repository.upgradePlan('pro');

    expect(
      failureOf(result),
      const SubscriptionFailure(SubscriptionErrorCode.unknown),
    );
  });

  test('upgradePlan keeps the server status for 5xx errors', () async {
    source.updateError = const ServerException('internal', statusCode: 500);

    final result = await repository.upgradePlan('pro');

    expect(
      failureOf(result),
      const SubscriptionFailure(SubscriptionErrorCode.unknown, statusCode: 500),
    );
  });
}
