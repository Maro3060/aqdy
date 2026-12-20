import 'package:aqdy/core/error/failures.dart';

enum SubscriptionErrorCode { reauthRequired, network, unknown }

/// A subscription action failure. The message is only the code name: it never
/// carries contract text or Firebase's own message.
final class SubscriptionFailure extends Failure {
  const SubscriptionFailure(this.code, {this.statusCode})
    : super('subscription');

  final SubscriptionErrorCode code;

  /// HTTP status when the server answered, kept so the cubit can reconcile a
  /// late 5xx that may still have saved the plan.
  final int? statusCode;

  @override
  List<Object?> get props => [code, statusCode];
}

/// The code to show for any failure: subscription codes as they are, a lost
/// connection as [SubscriptionErrorCode.network], everything else as unknown.
SubscriptionErrorCode subscriptionErrorCodeOf(Failure failure) =>
    switch (failure) {
      SubscriptionFailure(:final code) => code,
      NetworkFailure() => SubscriptionErrorCode.network,
      _ => SubscriptionErrorCode.unknown,
    };
