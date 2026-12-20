import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/subscription/domain/repositories/subscription_repository.dart';
import 'package:aqdy/features/subscription/domain/subscription_failure.dart';
import 'package:aqdy/features/subscription/presentation/cubit/subscription_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Owns the subscription plan shown by the subscription screen, plus the
/// upgrade action.
class SubscriptionCubit extends Cubit<SubscriptionState> {
  SubscriptionCubit(this._repository) : super(const SubscriptionState());

  final SubscriptionRepository _repository;

  /// Bumped by [load] so a stale response cannot overwrite newer state.
  int _generation = 0;

  /// `GET /v1/me`.
  Future<void> load() async {
    final generation = ++_generation;
    emit(
      state.copyWith(
        status: SubscriptionStatus.loading,
        clearLoadError: true,
        clearActionError: true,
        clearBusyAction: true,
      ),
    );
    final result = await _repository.getPlan();
    if (isClosed || generation != _generation) return;
    switch (result) {
      case Success(:final value):
        emit(
          state.copyWith(
            status: SubscriptionStatus.loaded,
            plan: value,
            clearLoadError: true,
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
    _generation++;
    if (state != const SubscriptionState()) emit(const SubscriptionState());
  }

  /// `PUT /v1/me/plan` — switches to [plan].
  Future<bool> upgradePlan(String plan) async {
    if (state.isBusy) return false;
    final generation = _generation;
    emit(
      state.copyWith(
        busyAction: SubscriptionAction.upgradePlan,
        clearActionError: true,
      ),
    );
    final result = await _repository.upgradePlan(plan);
    if (isClosed) return false;
    if (generation != _generation) {
      if (state.busyAction == SubscriptionAction.upgradePlan) {
        emit(state.copyWith(clearBusyAction: true));
      }
      return false;
    }
    switch (result) {
      case Success(:final value):
        emit(state.copyWith(plan: value, clearBusyAction: true));
        return true;
      case ResultFailure(:final failure):
        emit(
          state.copyWith(
            actionError: subscriptionErrorCodeOf(failure),
            clearBusyAction: true,
          ),
        );
        return false;
    }
  }

  /// Dismisses the current action error after the screen shows it.
  void clearActionError() {
    if (state.actionError != null) {
      emit(state.copyWith(clearActionError: true));
    }
  }
}
