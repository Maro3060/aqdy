import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/settings/domain/entities/settings_profile.dart';

/// The user's profile and account actions used by settings.
abstract interface class SettingsRepository {
  /// `GET /v1/me`.
  Future<Result<SettingsProfile>> getProfile();

  /// `PUT /v1/me` with only `locale`.
  Future<Result<SettingsProfile>> updateLocale(String locale);

  /// `DELETE /v1/me`, then deletes the Firebase account.
  Future<Result<void>> deleteAccount();

  /// Firebase sign-out.
  Future<Result<void>> signOut();
}
