import 'package:equatable/equatable.dart';

/// The signed-in Firebase user, as far as auth needs it.
class AuthUser extends Equatable {
  const AuthUser({required this.uid, this.email, this.displayName});

  final String uid;
  final String? email;

  /// Name from the sign-in provider (Google), used to prefill the profile.
  final String? displayName;

  @override
  List<Object?> get props => [uid, email, displayName];
}
