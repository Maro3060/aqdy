import 'package:aqdy/core/error/failures.dart';
import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/subscription/domain/entities/subscription_plan.dart';
import 'package:aqdy/features/subscription/domain/repositories/subscription_repository.dart';
import 'package:aqdy/features/subscription/domain/subscription_failure.dart';
import 'package:aqdy/features/subscription/presentation/cubit/subscription_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Owns the subscription plan shown by the subscription screen, plus the
/// upgrade action.
class SubscriptionCubit extends Cubit<SubscriptionState> {
  SubscriptionCubit(this._repository) : super(const SubscriptionState());

  final SubscriptionRepository _repository;

  /// Bumped by [reset] so responses from an old session are ignored.
  int _sessionGeneration = 0;

  /// Bumped by [load] so a stale GET cannot overwrite a newer load.
  int _loadGeneration = 0;

  /// The running upgrade, if any; [load] waits for it before re-reading.
  Future<bool>? _pendingUpgrade;

  /// The plan a failed upgrade was trying to reach, until a later load shows
  /// it is current. Used to clear an old error once the server caught up.
  PlanTier? _unconfirmedTarget;

  /// `GET /v1/me`.
  Future<void> load() async {
    final session = _sessionGeneration;
    final pending = _pendingUpgrade;
    if (pending != null) {
      await pending;
      if (isClosed || session != _sessionGeneration) return;
    }
    final load = ++_loadGeneration;
    emit(
      state.copyWith(
        status: SubscriptionStatus.loading,
        clearLoadError: true,
        clearBusyAction: true,
      ),
    );
    final result = await _repository.getPlan();
    if (isClosed || session != _sessionGeneration || load != _loadGeneration) {
      return;
    }
    switch (result) {
      case Success(:final value):
        final reachedTarget = _unconfirmedTarget == value.plan;
        if (reachedTarget) _unconfirmedTarget = null;
        emit(
          state.copyWith(
            status: SubscriptionStatus.loaded,
            plan: value,
            clearLoadError: true,
            clearActionError: reachedTarget,
          ),
        );
      case ResultFailure(:final failure):
        emit(
          state.copyWith(
            status: SubscriptionStatus.failure,
            loadError: subscriptionErrorCodeOf(failure),
          ),
        );
    }
  }

  Future<void> retry() => load();

  /// Clears the plan and errors back to the initial state.
  void reset() {
    _sessionGeneration++;
    _loadGeneration++;
    _pendingUpgrade = null;
    _unconfirmedTarget = null;
    if (state != const SubscriptionState()) emit(const SubscriptionState());
  }

  /// `PUT /v1/me/plan` — switches to [plan].
  Future<bool> upgradePlan(String plan) {
    if (state.isBusy) return Future.value(false);
    final future = _performUpgrade(plan);
    _pendingUpgrade = future;
    return _awaitUpgrade(future);
  }

  Future<bool> _awaitUpgrade(Future<bool> future) async {
    try {
      return await future;
    } finally {
      if (identical(_pendingUpgrade, future)) _pendingUpgrade = null;
    }
  }

  Future<bool> _performUpgrade(String plan) async {
    final session = _sessionGeneration;
    final target = _targetTier(plan);
    _unconfirmedTarget = null;
    emit(
      state.copyWith(
        busyAction: SubscriptionAction.upgradePlan,
        clearActionError: true,
      ),
    );
    final result = await _repository.upgradePlan(plan);
    if (isClosed || session != _sessionGeneration) return false;
    switch (result) {
      case Success(:final value):
        _unconfirmedTarget = null;
        emit(state.copyWith(plan: value, clearBusyAction: true));
        return true;
      case ResultFailure(:final failure):
        final code = subscriptionErrorCodeOf(failure);
        if (_isReconcilable(failure)) {
          return _reconcileAfterFailure(plan, session, code);
        }
        _unconfirmedTarget = target;
        emit(state.copyWith(actionError: code, clearBusyAction: true));
        return false;
    }
  }

  Future<bool> _reconcileAfterFailure(
    String plan,
    int session,
    SubscriptionErrorCode code,
  ) async {
    final target = _targetTier(plan);
    final result = await _repository.getPlan();
    if (isClosed || session != _sessionGeneration) return false;
    switch (result) {
      case Success(:final value):
        final reachedTarget = target == value.plan;
        _unconfirmedTarget = reachedTarget ? null : target;
        emit(
          state.copyWith(
            plan: value,
            clearBusyAction: true,
            actionError: reachedTarget ? null : code,
            clearActionError: reachedTarget,
          ),
        );
        return reachedTarget;
      case ResultFailure():
        _unconfirmedTarget = target;
        emit(state.copyWith(actionError: code, clearBusyAction: true));
        return false;
    }
  }

  /// Whether a failed upgrade may still have been saved by the server, so the
  /// plan should be re-read: a lost connection or a late 5xx response.
  bool _isReconcilable(Failure failure) => switch (failure) {
    SubscriptionFailure(:final code, :final statusCode) =>
      code == SubscriptionErrorCode.network ||
          (statusCode != null && statusCode >= 500 && statusCode < 600),
    NetworkFailure() => true,
    _ => false,
  };

  PlanTier _targetTier(String plan) =>
      plan == 'pro' ? PlanTier.pro : PlanTier.standard;

  /// Dismisses the current action error after the screen shows it.
  void clearActionError() {
    if (state.actionError != null) {
      emit(state.copyWith(clearActionError: true));
    }
  }
}
