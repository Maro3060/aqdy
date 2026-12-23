import 'package:aqdy/features/subscription/domain/entities/subscription_plan.dart';
import 'package:aqdy/features/subscription/domain/subscription_failure.dart';
import 'package:equatable/equatable.dart';

enum SubscriptionStatus { initial, loading, loaded, failure }

/// An async action the subscription screen can be busy with.
enum SubscriptionAction { upgradePlan }

class SubscriptionState extends Equatable {
  const SubscriptionState({
    this.status = SubscriptionStatus.initial,
    this.plan,
    this.loadError,
    this.actionError,
    this.busyAction,
  });

  final SubscriptionStatus status;
  final SubscriptionPlan? plan;

  /// Why loading the plan failed, when [status] is failure.
  final SubscriptionErrorCode? loadError;

  /// Why the last upgrade failed, cleared on the next action.
  final SubscriptionErrorCode? actionError;

  /// The action currently running, or null.
  final SubscriptionAction? busyAction;

  bool get isBusy => busyAction != null;

  SubscriptionState copyWith({
    SubscriptionStatus? status,
    SubscriptionPlan? plan,
    bool clearPlan = false,
    SubscriptionErrorCode? loadError,
    bool clearLoadError = false,
    SubscriptionErrorCode? actionError,
    bool clearActionError = false,
    SubscriptionAction? busyAction,
    bool clearBusyAction = false,
  }) => SubscriptionState(
    status: status ?? this.status,
    plan: clearPlan ? null : plan ?? this.plan,
    loadError: clearLoadError ? null : loadError ?? this.loadError,
    actionError: clearActionError ? null : actionError ?? this.actionError,
    busyAction: clearBusyAction ? null : busyAction ?? this.busyAction,
  );

  @override
  List<Object?> get props => [
    status,
    plan,
    loadError,
    actionError,
    busyAction,
  ];
}
