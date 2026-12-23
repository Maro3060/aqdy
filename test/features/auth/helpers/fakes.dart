import 'dart:async';

import 'package:aqdy/core/error/failures.dart';
import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/auth/domain/entities/auth_user.dart';
import 'package:aqdy/features/auth/domain/entities/profile.dart';
import 'package:aqdy/features/auth/domain/repositories/auth_repository.dart';
import 'package:aqdy/features/auth/domain/repositories/profile_repository.dart';

const testUser = AuthUser(
  uid: 'uid-1',
  email: 'user@example.com',
  displayName: 'Sara Ali',
);
const completeProfile = Profile(
  fullName: 'Sara Ali',
  gender: Gender.female,
  age: 30,
);

/// Records calls and answers with the results set on it.
class FakeAuthRepository implements AuthRepository {
  Result<AuthUser> signInResult = const Result.success(testUser);
  Result<AuthUser> signUpResult = const Result.success(testUser);
  Result<AuthUser> googleResult = const Result.success(testUser);
  Result<void> resetResult = const Result.success(null);

  final calls = <String>[];

  @override
  AuthUser? currentUser;

  /// Add users (or null) here to emit auth state changes.
  final authStates = StreamController<AuthUser?>.broadcast();

  @override
  Stream<AuthUser?> authStateChanges() => authStates.stream;

  @override
  Future<Result<AuthUser>> signIn({
    required String email,
    required String password,
  }) async {
    calls.add('signIn:$email');
    return signInResult;
  }

  @override
  Future<Result<AuthUser>> signUp({
    required String email,
    required String password,
  }) async {
    calls.add('signUp:$email');
    return signUpResult;
  }

  @override
  Future<Result<AuthUser>> signInWithGoogle() async {
    calls.add('google');
    return googleResult;
  }

  @override
  Future<Result<void>> sendPasswordReset({required String email}) async {
    calls.add('reset:$email');
    return resetResult;
  }
}

class FakeProfileRepository implements ProfileRepository {
  Result<Profile> getResult = const Result.success(completeProfile);

  /// Answers to updateProfile, used in order; the last one repeats.
  List<Result<Profile>> updateResults = [const Result.success(completeProfile)];

  final updates = <Map<String, Object?>>[];
  int gets = 0;

  @override
  Future<Result<Profile>> getProfile() async {
    gets++;
    return getResult;
  }

  @override
  Future<Result<Profile>> updateProfile({
    String? fullName,
    Gender? gender,
    int? age,
    String? locale,
  }) async {
    updates.add({
      'fullName': fullName,
      'gender': gender,
      'age': age,
      'locale': locale,
    });
    final index = updates.length - 1;
    return updateResults[index < updateResults.length
        ? index
        : updateResults.length - 1];
  }
}

const networkFailure = NetworkFailure('offline');
