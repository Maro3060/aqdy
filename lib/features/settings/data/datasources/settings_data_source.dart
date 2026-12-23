import 'package:aqdy/features/settings/domain/entities/settings_profile.dart';

/// `GET/PUT/DELETE /v1/me`. Throws core exceptions (`ServerException`, ...).
abstract interface class SettingsDataSource {
  Future<SettingsProfile> getMe();

  Future<SettingsProfile> updateLocale(String locale);

  Future<void> deleteMe();
}
