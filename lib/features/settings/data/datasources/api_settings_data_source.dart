import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/core/network/api_client.dart';
import 'package:aqdy/features/settings/data/datasources/settings_data_source.dart';
import 'package:aqdy/features/settings/domain/entities/settings_profile.dart';

/// [SettingsDataSource] on the real `GET/PUT/DELETE /v1/me`
/// (docs/api-contract.md).
class ApiSettingsDataSource implements SettingsDataSource {
  const ApiSettingsDataSource(this._api);

  static const _path = '/v1/me';

  final ApiClient _api;

  @override
  Future<SettingsProfile> getMe() async => _toProfile(await _api.get(_path));

  @override
  Future<SettingsProfile> updateLocale(String locale) async => _toProfile(
    await _api.put(_path, data: {'locale': locale}),
  );

  @override
  Future<void> deleteMe() async {
    await _api.delete(_path);
  }

  static SettingsProfile _toProfile(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const ServerException('invalid_response');
    }
    final usage = json['usage'];
    if (usage is! Map<String, dynamic>) {
      throw const ServerException('invalid_response');
    }
    return SettingsProfile(
      uid: json['uid'] as String? ?? '',
      email: json['email'] as String? ?? '',
      fullName: json['full_name'] as String?,
      gender: json['gender'] as String?,
      age: json['age'] as int?,
      locale: json['locale'] as String? ?? 'en',
      plan: json['plan'] == 'pro' ? PlanTier.pro : PlanTier.standard,
      usage: Usage(
        period: usage['period'] as String? ?? '',
        scans: usage['scans'] as int? ?? 0,
        scansLimit: usage['scans_limit'] as int?,
        exports: usage['exports'] as int? ?? 0,
        exportsLimit: usage['exports_limit'] as int?,
      ),
    );
  }
}
