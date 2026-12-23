import 'package:aqdy/features/auth/domain/entities/profile.dart';

/// `GET/PUT /v1/me`. Throws core exceptions (`ServerException`, ...).
abstract interface class ProfileDataSource {
  Future<Profile> getMe();

  Future<Profile> putMe({
    String? fullName,
    Gender? gender,
    int? age,
    String? locale,
  });
}
