import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/core/network/api_client.dart';
import 'package:aqdy/features/auth/data/datasources/profile_data_source.dart';
import 'package:aqdy/features/auth/domain/entities/profile.dart';

/// [ProfileDataSource] on the real `GET/PUT /v1/me` (docs/api-contract.md).
class ApiProfileDataSource implements ProfileDataSource {
  const ApiProfileDataSource(this._api);

  static const _path = '/v1/me';

  final ApiClient _api;

  @override
  Future<Profile> getMe() async => _toProfile(await _api.get(_path));

  @override
  Future<Profile> putMe({
    String? fullName,
    Gender? gender,
    int? age,
    String? locale,
  }) async => _toProfile(
    await _api.put(
      _path,
      data: {
        'full_name': ?fullName,
        'gender': ?gender?.name,
        'age': ?age,
        'locale': ?locale,
      },
    ),
  );

  static Profile _toProfile(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const ServerException('invalid_response');
    }
    final gender = json['gender'];
    return Profile(
      fullName: json['full_name'] as String?,
      gender: Gender.values.where((g) => g.name == gender).firstOrNull,
      age: json['age'] as int?,
    );
  }
}
