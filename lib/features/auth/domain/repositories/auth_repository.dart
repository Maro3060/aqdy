import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/auth/domain/entities/auth_user.dart';

/// Firebase Auth sign-in. Failures are [AuthFailure]s.
abstract interface class AuthRepository {
  /// The signed-in user, or null when signed out.
  Stream<AuthUser?> authStateChanges();

  Future<Result<AuthUser>> signIn({
    required String email,
    required String password,
  });

  Future<Result<AuthUser>> signUp({
    required String email,
    required String password,
  });

  Future<Result<AuthUser>> signInWithGoogle();
}
