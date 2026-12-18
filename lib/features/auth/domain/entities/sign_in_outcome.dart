import 'package:equatable/equatable.dart';

enum AuthDestination { home, completeProfile }

/// Where to go after a successful sign-in or sign-up.
class SignInOutcome extends Equatable {
  const SignInOutcome(this.destination, {this.prefillName});

  final AuthDestination destination;

  /// Name to prefill on the complete-profile screen.
  final String? prefillName;

  @override
  List<Object?> get props => [destination, prefillName];
}
