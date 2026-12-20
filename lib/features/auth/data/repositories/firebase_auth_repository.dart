import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/auth/domain/auth_failure.dart';
import 'package:aqdy/features/auth/domain/entities/auth_user.dart';
import 'package:aqdy/features/auth/domain/repositories/auth_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Maps a [FirebaseAuthException.code] to an [AuthErrorCode].
AuthErrorCode mapFirebaseAuthCode(String code) => switch (code) {
  'invalid-credential' ||
  'wrong-password' ||
  'user-not-found' ||
  'invalid-email' ||
  'user-disabled' => AuthErrorCode.invalidCredentials,
  'email-already-in-use' => AuthErrorCode.emailInUse,
  'weak-password' => AuthErrorCode.weakPassword,
  'network-request-failed' => AuthErrorCode.network,
  'too-many-requests' => AuthErrorCode.tooManyRequests,
  'web-context-canceled' ||
  'web-context-cancelled' ||
  'canceled' ||
  'popup-closed-by-user' => AuthErrorCode.cancelled,
  _ => AuthErrorCode.unknown,
};

/// [AuthRepository] on Firebase Auth. With a [GoogleSignIn], Google uses the
/// native account picker; without one, `signInWithProvider` (a browser page).
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth, {GoogleSignIn? googleSignIn})
    : _google = googleSignIn;

  final FirebaseAuth _auth;
  final GoogleSignIn? _google;

  /// The plugin must be initialized exactly once, before any other call.
  late final Future<void>? _googleReady = _google?.initialize();

  @override
  AuthUser? get currentUser => switch (_auth.currentUser) {
    final user? => _toAuthUser(user),
    null => null,
  };

  @override
  Stream<AuthUser?> authStateChanges() => _auth.authStateChanges().map(
    (user) => user == null ? null : _toAuthUser(user),
  );

  @override
  Future<Result<AuthUser>> signIn({
    required String email,
    required String password,
  }) => _guard(
    () => _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    ),
  );

  @override
  Future<Result<AuthUser>> signUp({
    required String email,
    required String password,
  }) => _guard(
    () => _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    ),
  );

  @override
  Future<Result<AuthUser>> signInWithGoogle() => _guard(() async {
    final google = _google;
    if (google == null) return _auth.signInWithProvider(GoogleAuthProvider());

    await _googleReady;
    final idToken = (await google.authenticate()).authentication.idToken;
    if (idToken == null) throw StateError('No Google ID token.');
    return _auth.signInWithCredential(
      GoogleAuthProvider.credential(idToken: idToken),
    );
  });

  @override
  Future<Result<void>> sendPasswordReset({required String email}) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return const Result.success(null);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') return const Result.success(null);
      return Result.failure(AuthFailure(mapFirebaseAuthCode(e.code)));
    } catch (_) {
      return const Result.failure(AuthFailure(AuthErrorCode.unknown));
    }
  }

  /// Never logs or keeps Firebase's message: it can contain the email.
  Future<Result<AuthUser>> _guard(
    Future<UserCredential> Function() call,
  ) async {
    try {
      final user = (await call()).user;
      if (user == null) {
        return const Result.failure(AuthFailure(AuthErrorCode.unknown));
      }
      return Result.success(_toAuthUser(user));
    } on FirebaseAuthException catch (e) {
      return Result.failure(AuthFailure(mapFirebaseAuthCode(e.code)));
    } on GoogleSignInException catch (e) {
      return Result.failure(
        AuthFailure(
          e.code == GoogleSignInExceptionCode.canceled
              ? AuthErrorCode.cancelled
              : AuthErrorCode.unknown,
        ),
      );
    } catch (_) {
      return const Result.failure(AuthFailure(AuthErrorCode.unknown));
    }
  }

  static AuthUser _toAuthUser(User user) =>
      AuthUser(uid: user.uid, email: user.email, displayName: user.displayName);
}
