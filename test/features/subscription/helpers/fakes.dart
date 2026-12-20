import 'dart:async';

import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/core/error/failures.dart';
import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/subscription/data/datasources/subscription_data_source.dart';
import 'package:aqdy/features/subscription/domain/entities/subscription_plan.dart';

Failure? failureOf<T>(Result<T> result) => switch (result) {
  ResultFailure(:final failure) => failure,
  _ => null,
};

T? valueOf<T>(Result<T> result) => switch (result) {
  Success(:final value) => value,
  _ => null,
};

const samplePlan = SubscriptionPlan(
  uid: 'uid-1',
  email: 'sarah@example.com',
  plan: PlanTier.standard,
  usage: Usage(
    period: '2026-12',
    scans: 3,
    scansLimit: 10,
    exports: 1,
    exportsLimit: 5,
  ),
);

class FakeSubscriptionDataSource implements SubscriptionDataSource {
  FakeSubscriptionDataSource({SubscriptionPlan? initialPlan})
    : plan = initialPlan ?? samplePlan;

  SubscriptionPlan? plan;

  Object? getError;
  Object? updateError;

  /// When true, a failing upgrade still saves the new plan before throwing,
  /// simulating a lost response after the server committed the change.
  bool persistUpdateBeforeError = false;
  final calls = <String>[];

  /// When set, `getPlan` waits for this gate before answering.
  Completer<void>? getGate;

  /// When set, `upgradePlan` waits for this gate before answering.
  Completer<void>? updateGate;

  @override
  Future<SubscriptionPlan> getPlan() async {
    calls.add('getPlan');
    final gate = getGate;
    if (gate != null) await gate.future;
    if (getError != null) throw getError!;
    final current = plan;
    if (current == null) {
      throw const ServerException('not_found', statusCode: 404);
    }
    return current;
  }

  @override
  Future<SubscriptionPlan> upgradePlan(String plan) async {
    calls.add('upgradePlan:$plan');
    final gate = updateGate;
    if (gate != null) await gate.future;
    final current = this.plan ?? samplePlan;
    final newPlan = plan == 'pro' ? PlanTier.pro : PlanTier.standard;
    if (updateError != null) {
      if (persistUpdateBeforeError) {
        this.plan = current.copyWith(plan: newPlan);
      }
      throw updateError!;
    }
    return this.plan = current.copyWith(plan: newPlan);
  }
}
