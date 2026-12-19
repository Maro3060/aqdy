import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/features/settings/data/datasources/settings_data_source.dart';
import 'package:aqdy/features/settings/domain/entities/settings_profile.dart';

/// In-memory stand-in for `/v1/me`, used when the app has no BASE_URL
/// (frontend-only work). Profiles are lost on restart.
class FakeSettingsDataSource implements SettingsDataSource {
  FakeSettingsDataSource({SettingsProfile? initialProfile})
    : _profile = initialProfile ?? defaultProfile;

  /// A made-up profile for the preview and tests.
  static const defaultProfile = SettingsProfile(
    uid: 'fake-uid',
    email: 'sarah.mansoor@legalhub.ae',
    fullName: 'Sarah Al-Mansoor',
    gender: 'female',
    age: 30,
    locale: 'en',
    plan: PlanTier.standard,
    usage: Usage(
      period: '2026-12',
      scans: 3,
      scansLimit: 10,
      exports: 1,
      exportsLimit: 5,
    ),
  );

  SettingsProfile? _profile;

  @override
  Future<SettingsProfile> getMe() async {
    final profile = _profile;
    if (profile == null) {
      throw const ServerException('not_found', statusCode: 404);
    }
    return profile;
  }

  @override
  Future<SettingsProfile> updateLocale(String locale) async {
    final profile = _profile;
    if (profile == null) {
      throw const ServerException('not_found', statusCode: 404);
    }
    return _profile = profile.copyWith(locale: locale);
  }

  @override
  Future<void> deleteMe() async {
    _profile = null;
  }
}
