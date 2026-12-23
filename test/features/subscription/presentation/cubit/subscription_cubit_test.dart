import 'dart:async';

import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/features/subscription/data/repositories/subscription_repository_impl.dart';
import 'package:aqdy/features/subscription/domain/entities/subscription_plan.dart';
import 'package:aqdy/features/subscription/domain/subscription_failure.dart';
import 'package:aqdy/features/subscription/presentation/cubit/subscription_cubit.dart';
import 'package:aqdy/features/subscription/presentation/cubit/subscription_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../settings/helpers/collect.dart';
import '../../helpers/fakes.dart';

void main() {
  late FakeSubscriptionDataSource source;
  late SubscriptionCubit cubit;

  setUp(() {
    source = FakeSubscriptionDataSource();
    cubit = SubscriptionCubit(
      SubscriptionRepositoryImpl(source, const FailureMapper()),
    );
  });

  tearDown(() => cubit.close());

  test('starts initial without a plan', () {
    expect(cubit.state, const SubscriptionState());
    expect(cubit.state.status, SubscriptionStatus.initial);
    expect(cubit.state.plan, isNull);
  });

  test('load emits loading then the plan', () async {
    final states = await collect(cubit, cubit.load);

    expect(states, [
      const SubscriptionState(status: SubscriptionStatus.loading),
      SubscriptionState(status: SubscriptionStatus.loaded, plan: samplePlan),
    ]);
  });

  test('load failure shows the network error and retry loads again', () async {
    source.getError = const NetworkException('offline');

    await cubit.load();

    expect(cubit.state.status, SubscriptionStatus.failure);
    expect(cubit.state.loadError, SubscriptionErrorCode.network);
    expect(cubit.state.plan, isNull);

    source.getError = null;
    await cubit.retry();

    expect(cubit.state.status, SubscriptionStatus.loaded);
    expect(cubit.state.loadError, isNull);
    expect(cubit.state.plan, samplePlan);
  });

  test('load failure maps other errors to unknown', () async {
    source.getError = StateError('boom');

    await cubit.load();

    expect(cubit.state.loadError, SubscriptionErrorCode.unknown);
  });

  test('upgradePlan sends the plan and updates the state', () async {
    await cubit.load();

    final ok = await cubit.upgradePlan('pro');

    expect(ok, isTrue);
    expect(source.calls, ['getPlan', 'upgradePlan:pro']);
    expect(cubit.state.plan?.plan, PlanTier.pro);
    expect(cubit.state.busyAction, isNull);
    expect(cubit.state.actionError, isNull);
  });

  test('upgradePlan switches back to standard', () async {
    await cubit.load();

    await cubit.upgradePlan('pro');
    final ok = await cubit.upgradePlan('standard');

    expect(ok, isTrue);
    expect(cubit.state.plan?.plan, PlanTier.standard);
  });

  test('upgradePlan failure sets a clearable action error', () async {
    await cubit.load();
    source.updateError = const NetworkException('offline');

    final ok = await cubit.upgradePlan('pro');

    expect(ok, isFalse);
    expect(cubit.state.actionError, SubscriptionErrorCode.network);
    expect(cubit.state.plan?.plan, PlanTier.standard);

    cubit.clearActionError();

    expect(cubit.state.actionError, isNull);
  });

  test('upgradePlan reports unknown failure for other errors', () async {
    await cubit.load();
    source.updateError = StateError('boom');

    final ok = await cubit.upgradePlan('pro');

    expect(ok, isFalse);
    expect(cubit.state.actionError, SubscriptionErrorCode.unknown);
  });

  test('upgradePlan returns false when already busy upgrading', () async {
    await cubit.load();
    final gate = Completer<void>();
    source.updateGate = gate;

    final upgrading = cubit.upgradePlan('pro');
    final busy = cubit.upgradePlan('standard');
    gate.complete();
    await upgrading;

    expect(await busy, isFalse);
  });

  test('reset clears a loaded plan and allows loading again', () async {
    await cubit.load();

    cubit.reset();

    expect(cubit.state, const SubscriptionState());
    await cubit.load();
    expect(source.calls, ['getPlan', 'getPlan']);
    expect(cubit.state.plan, samplePlan);
  });

  test('reset ignores a load that finishes afterwards', () async {
    final gate = source.getGate = Completer<void>();

    final loading = cubit.load();
    cubit.reset();
    gate.complete();
    await loading;

    expect(cubit.state, const SubscriptionState());
  });

  test('a new action clears the previous action error', () async {
    await cubit.load();
    source.updateError = const NetworkException('offline');
    await cubit.upgradePlan('pro');
    expect(cubit.state.actionError, SubscriptionErrorCode.network);

    source.updateError = null;
    final states = await collect(cubit, () => cubit.upgradePlan('standard'));

    expect(states.first.actionError, isNull);
    expect(cubit.state.actionError, isNull);
  });

  test('load waits for a pending upgrade before re-reading the plan', () async {
    await cubit.load();
    final updateGate = source.updateGate = Completer<void>();
    final upgrading = cubit.upgradePlan('pro');
    expect(cubit.state.busyAction, SubscriptionAction.upgradePlan);

    final loading = cubit.load();
    await Future<void>.delayed(Duration.zero);

    expect(source.calls, ['getPlan', 'upgradePlan:pro']);
    expect(cubit.state.busyAction, SubscriptionAction.upgradePlan);

    source.updateGate = null;
    updateGate.complete();
    expect(await upgrading, isTrue);
    await loading;

    expect(source.calls, ['getPlan', 'upgradePlan:pro', 'getPlan']);
    expect(cubit.state.busyAction, isNull);
    expect(cubit.state.status, SubscriptionStatus.loaded);
    expect(cubit.state.plan?.plan, PlanTier.pro);
  });

  test(
    'a stale upgrade result after reset does not leave the cubit busy',
    () async {
      await cubit.load();
      final updateGate = source.updateGate = Completer<void>();
      final upgrading = cubit.upgradePlan('pro');

      cubit.reset();
      updateGate.complete();

      expect(await upgrading, isFalse);
      expect(cubit.state, const SubscriptionState());

      source.updateGate = null;
      await cubit.load();
      expect(await cubit.upgradePlan('pro'), isTrue);
      expect(cubit.state.plan?.plan, PlanTier.pro);
    },
  );

  test(
    'network failure re-reads the plan and succeeds if the server saved it',
    () async {
      await cubit.load();
      source
        ..updateError = const NetworkException('connection reset')
        ..persistUpdateBeforeError = true;

      final ok = await cubit.upgradePlan('pro');

      expect(ok, isTrue);
      expect(source.calls, ['getPlan', 'upgradePlan:pro', 'getPlan']);
      expect(cubit.state.plan?.plan, PlanTier.pro);
      expect(cubit.state.actionError, isNull);
      expect(cubit.state.busyAction, isNull);
    },
  );

  test(
    'network failure keeps the error when the re-read still shows the old plan',
    () async {
      await cubit.load();
      source.updateError = const NetworkException('offline');

      final ok = await cubit.upgradePlan('pro');

      expect(ok, isFalse);
      expect(source.calls, ['getPlan', 'upgradePlan:pro', 'getPlan']);
      expect(cubit.state.plan?.plan, PlanTier.standard);
      expect(cubit.state.actionError, SubscriptionErrorCode.network);
      expect(cubit.state.busyAction, isNull);
    },
  );

  test('network failure keeps the error when the re-read also fails', () async {
    await cubit.load();
    source
      ..updateError = const NetworkException('offline')
      ..getError = const NetworkException('offline');

    final ok = await cubit.upgradePlan('pro');

    expect(ok, isFalse);
    expect(source.calls, ['getPlan', 'upgradePlan:pro', 'getPlan']);
    expect(cubit.state.plan?.plan, PlanTier.standard);
    expect(cubit.state.actionError, SubscriptionErrorCode.network);
    expect(cubit.state.busyAction, isNull);
  });

  test(
    'load keeps an action error from an upgrade that failed off-screen',
    () async {
      await cubit.load();
      source.updateError = const NetworkException('offline');
      await cubit.upgradePlan('pro');
      expect(cubit.state.actionError, SubscriptionErrorCode.network);

      source.updateError = null;
      await cubit.load();

      expect(cubit.state.status, SubscriptionStatus.loaded);
      expect(cubit.state.actionError, SubscriptionErrorCode.network);
    },
  );

  test(
    'load clears the old error once the server shows the target plan',
    () async {
      await cubit.load();
      source
        ..updateError = const NetworkException('offline')
        ..getError = const NetworkException('offline')
        ..persistUpdateBeforeError = true;

      expect(await cubit.upgradePlan('pro'), isFalse);
      expect(cubit.state.actionError, SubscriptionErrorCode.network);
      expect(cubit.state.plan?.plan, PlanTier.standard);

      source
        ..updateError = null
        ..getError = null;
      await cubit.load();

      expect(cubit.state.plan?.plan, PlanTier.pro);
      expect(cubit.state.actionError, isNull);
    },
  );

  test(
    '5xx failure re-reads the plan and succeeds if the server saved it',
    () async {
      await cubit.load();
      source
        ..updateError = const ServerException('internal', statusCode: 500)
        ..persistUpdateBeforeError = true;

      final ok = await cubit.upgradePlan('pro');

      expect(ok, isTrue);
      expect(source.calls, ['getPlan', 'upgradePlan:pro', 'getPlan']);
      expect(cubit.state.plan?.plan, PlanTier.pro);
      expect(cubit.state.actionError, isNull);
      expect(cubit.state.busyAction, isNull);
    },
  );

  test(
    '5xx failure keeps the unknown error when the re-read shows the old plan',
    () async {
      await cubit.load();
      source.updateError = const ServerException(
        'bad gateway',
        statusCode: 502,
      );

      final ok = await cubit.upgradePlan('pro');

      expect(ok, isFalse);
      expect(source.calls, ['getPlan', 'upgradePlan:pro', 'getPlan']);
      expect(cubit.state.plan?.plan, PlanTier.standard);
      expect(cubit.state.actionError, SubscriptionErrorCode.unknown);
      expect(cubit.state.busyAction, isNull);
    },
  );

  test(
    '5xx failure keeps the unknown error when the re-read also fails',
    () async {
      await cubit.load();
      source
        ..updateError = const ServerException('internal', statusCode: 500)
        ..getError = const NetworkException('offline');

      final ok = await cubit.upgradePlan('pro');

      expect(ok, isFalse);
      expect(source.calls, ['getPlan', 'upgradePlan:pro', 'getPlan']);
      expect(cubit.state.actionError, SubscriptionErrorCode.unknown);
      expect(cubit.state.busyAction, isNull);
    },
  );

  test('4xx failure does not re-read the plan', () async {
    await cubit.load();
    source.updateError = const ServerException('bad request', statusCode: 400);

    final ok = await cubit.upgradePlan('pro');

    expect(ok, isFalse);
    expect(source.calls, ['getPlan', 'upgradePlan:pro']);
    expect(cubit.state.actionError, SubscriptionErrorCode.unknown);
    expect(cubit.state.busyAction, isNull);
  });
}
