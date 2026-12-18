import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/auth/data/repositories/firebase_auth_repository.dart';
import 'package:aqdy/features/auth/domain/auth_failure.dart';
import 'package:aqdy/features/auth/domain/entities/auth_user.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeUser extends Fake implements User {
  _FakeUser(this.uid, this.email, this.displayName);

  @override
  final String uid;
  @override
  final String? email;
  @override
  final String? displayName;
}

class _FakeCredential extends Fake implements UserCredential {
  _FakeCredential(this.user);

  @override
  final User? user;
}

class _FakeFirebaseAuth extends Fake implements FirebaseAuth {
  Object? error;
  User? user = _FakeUser('uid-1', 'user@example.com', 'Sara Ali');
  final calls = <String>[];
  AuthProvider? provider;

  Future<UserCredential> _answer() async {
    if (error != null) throw error!;
    return _FakeCredential(user);
  }

  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) {
    calls.add('signIn:$email');
    return _answer();
  }

  @override
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) {
    calls.add('create:$email');
    return _answer();
  }

  @override
  Future<UserCredential> signInWithProvider(AuthProvider provider) {
    this.provider = provider;
    calls.add('provider');
    return _answer();
  }

  @override
  Future<void> sendPasswordResetEmail({
    required String email,
    ActionCodeSettings? actionCodeSettings,
  }) async {
    calls.add('reset:$email');
    if (error != null) throw error!;
  }

  @override
  Stream<User?> authStateChanges() => Stream.fromIterable([user, null]);

  @override
  User? get currentUser => user;
}

void main() {
  late _FakeFirebaseAuth firebase;
  late FirebaseAuthRepository repository;

  setUp(() {
    firebase = _FakeFirebaseAuth();
    repository = FirebaseAuthRepository(firebase);
  });

  const expectedUser = AuthUser(
    uid: 'uid-1',
    email: 'user@example.com',
    displayName: 'Sara Ali',
  );

  group('mapFirebaseAuthCode', () {
    test('maps known codes', () {
      const cases = {
        'invalid-credential': AuthErrorCode.invalidCredentials,
        'wrong-password': AuthErrorCode.invalidCredentials,
        'user-not-found': AuthErrorCode.invalidCredentials,
        'invalid-email': AuthErrorCode.invalidCredentials,
        'user-disabled': AuthErrorCode.invalidCredentials,
        'email-already-in-use': AuthErrorCode.emailInUse,
        'weak-password': AuthErrorCode.weakPassword,
        'network-request-failed': AuthErrorCode.network,
        'too-many-requests': AuthErrorCode.tooManyRequests,
        'web-context-canceled': AuthErrorCode.cancelled,
        'web-context-cancelled': AuthErrorCode.cancelled,
        'canceled': AuthErrorCode.cancelled,
        'popup-closed-by-user': AuthErrorCode.cancelled,
        'something-new': AuthErrorCode.unknown,
      };
      cases.forEach((code, expected) {
        expect(mapFirebaseAuthCode(code), expected, reason: code);
      });
    });
  });

  test('signIn trims the email and returns the user', () async {
    final result = await repository.signIn(
      email: ' user@example.com ',
      password: 'secret1',
    );

    expect(firebase.calls, ['signIn:user@example.com']);
    expect(result, const Result.success(expectedUser));
  });

  test('signUp creates the account', () async {
    final result = await repository.signUp(
      email: 'user@example.com',
      password: 'secret1',
    );

    expect(firebase.calls, ['create:user@example.com']);
    expect(result, const Result.success(expectedUser));
  });

  test('signInWithGoogle uses the Google provider', () async {
    final result = await repository.signInWithGoogle();

    expect(firebase.provider, isA<GoogleAuthProvider>());
    expect(result, const Result.success(expectedUser));
  });

  test('a Firebase error becomes an AuthFailure with its code', () async {
    firebase.error = FirebaseAuthException(code: 'email-already-in-use');

    final result = await repository.signUp(
      email: 'user@example.com',
      password: 'secret1',
    );

    expect(
      result,
      const Result<AuthUser>.failure(AuthFailure(AuthErrorCode.emailInUse)),
    );
  });

  test('any other error is unknown', () async {
    firebase.error = StateError('boom');

    final result = await repository.signIn(
      email: 'user@example.com',
      password: 'secret1',
    );

    expect(
      result,
      const Result<AuthUser>.failure(AuthFailure(AuthErrorCode.unknown)),
    );
  });

  test('a credential without a user is unknown', () async {
    firebase.user = null;

    final result = await repository.signIn(
      email: 'user@example.com',
      password: 'secret1',
    );

    expect(
      result,
      const Result<AuthUser>.failure(AuthFailure(AuthErrorCode.unknown)),
    );
  });

  test('authStateChanges maps Firebase users', () async {
    expect(await repository.authStateChanges().toList(), [expectedUser, null]);
  });

  test('currentUser maps the Firebase user, or null', () {
    expect(repository.currentUser, expectedUser);

    firebase.user = null;
    expect(repository.currentUser, isNull);
  });

  group('sendPasswordReset', () {
    test('trims the email and sends the reset email', () async {
      final result = await repository.sendPasswordReset(
        email: ' user@example.com ',
      );

      expect(firebase.calls, ['reset:user@example.com']);
      expect(result, const Result<void>.success(null));
    });

    test('an unknown email answers as sent', () async {
      firebase.error = FirebaseAuthException(code: 'user-not-found');

      final result = await repository.sendPasswordReset(
        email: 'user@example.com',
      );

      expect(result, const Result<void>.success(null));
    });

    test('other Firebase errors keep their code', () async {
      firebase.error = FirebaseAuthException(code: 'too-many-requests');

      final result = await repository.sendPasswordReset(
        email: 'user@example.com',
      );

      expect(
        result,
        const Result<void>.failure(AuthFailure(AuthErrorCode.tooManyRequests)),
      );
    });
  });
}
