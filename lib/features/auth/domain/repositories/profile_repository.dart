import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/auth/domain/entities/profile.dart';

/// The user's profile (`GET/PUT /v1/me`).
abstract interface class ProfileRepository {
  /// The first call for a new user creates an empty profile.
  Future<Result<Profile>> getProfile();

  /// Updates only the fields given.
  Future<Result<Profile>> updateProfile({
    String? fullName,
    Gender? gender,
    int? age,
    String? locale,
  });
}
