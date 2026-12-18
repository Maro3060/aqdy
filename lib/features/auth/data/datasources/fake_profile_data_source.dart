import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/features/auth/data/datasources/profile_data_source.dart';
import 'package:aqdy/features/auth/domain/entities/profile.dart';

/// In-memory stand-in for `/v1/me` until A2 wires the real endpoint.
///
/// Behaves like the server: the first call for a user creates an empty row,
/// a put changes only the fields sent. Profiles are lost on restart.
class FakeProfileDataSource implements ProfileDataSource {
  FakeProfileDataSource({required String? Function() currentUid})
    : _currentUid = currentUid;

  final String? Function() _currentUid;
  final _profiles = <String, Profile>{};

  @override
  Future<Profile> getMe() async =>
      _profiles.putIfAbsent(_uid(), () => const Profile());

  @override
  Future<Profile> putMe({
    String? fullName,
    Gender? gender,
    int? age,
    String? locale,
  }) async {
    final uid = _uid();
    final updated = (_profiles[uid] ?? const Profile()).copyWith(
      fullName: fullName,
      gender: gender,
      age: age,
    );
    return _profiles[uid] = updated;
  }

  String _uid() =>
      _currentUid() ??
      (throw const ServerException('unauthorized', statusCode: 401));
}
