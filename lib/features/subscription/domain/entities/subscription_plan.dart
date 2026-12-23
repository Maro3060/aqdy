import 'package:equatable/equatable.dart';

enum PlanTier { standard, pro }

/// Monthly usage counters from `GET /v1/me` (`usage`).
class Usage extends Equatable {
  const Usage({
    required this.period,
    required this.scans,
    this.scansLimit,
    required this.exports,
    this.exportsLimit,
  });

  final String period;
  final int scans;

  /// Null when unlimited (Pro).
  final int? scansLimit;

  final int exports;

  /// Null when unlimited (Pro).
  final int? exportsLimit;

  bool get unlimitedScans => scansLimit == null;
  bool get unlimitedExports => exportsLimit == null;

  @override
  List<Object?> get props => [period, scans, scansLimit, exports, exportsLimit];
}

/// The profile fields the subscription screen shows.
class SubscriptionPlan extends Equatable {
  const SubscriptionPlan({
    required this.uid,
    required this.email,
    required this.plan,
    required this.usage,
  });

  final String uid;
  final String email;
  final PlanTier plan;
  final Usage usage;

  /// Whether the current plan is Pro.
  bool get isPro => plan == PlanTier.pro;

  SubscriptionPlan copyWith({
    String? email,
    PlanTier? plan,
    Usage? usage,
  }) => SubscriptionPlan(
    uid: uid,
    email: email ?? this.email,
    plan: plan ?? this.plan,
    usage: usage ?? this.usage,
  );

  @override
  List<Object?> get props => [uid, email, plan, usage];
}
