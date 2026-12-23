import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/core/error/failures.dart';
import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/auth/data/datasources/profile_data_source.dart';
import 'package:aqdy/features/auth/data/repositories/profile_repository_impl.dart';
import 'package:aqdy/features/auth/domain/entities/profile.dart';
import 'package:flutter_test/flutter_test.dart';

class _StubSource implements ProfileDataSource {
  Object? error;
  Map<String, Object?>? lastPut;

  @override
  Future<Profile> getMe() async {
    if (error != null) throw error!;
    return const Profile(fullName: 'Sara Ali');
  }

  @override
  Future<Profile> putMe({
    String? fullName,
    Gender? gender,
    int? age,
    String? locale,
  }) async {
    if (error != null) throw error!;
    lastPut = {
      'fullName': fullName,
      'gender': gender,
      'age': age,
      'locale': locale,
    };
    return Profile(fullName: fullName, gender: gender, age: age);
  }
}

void main() {
  late _StubSource source;
  late ProfileRepositoryImpl repository;

  setUp(() {
    source = _StubSource();
    repository = ProfileRepositoryImpl(source, const FailureMapper());
  });

  test('getProfile returns the profile', () async {
    expect(
      await repository.getProfile(),
      const Result.success(Profile(fullName: 'Sara Ali')),
    );
  });

  test('updateProfile passes every field through', () async {
    final result = await repository.updateProfile(
      fullName: 'Sara Ali',
      gender: Gender.female,
      age: 30,
      locale: 'ar',
    );

    expect(source.lastPut, {
      'fullName': 'Sara Ali',
      'gender': Gender.female,
      'age': 30,
      'locale': 'ar',
    });
    expect(
      result,
      const Result.success(
        Profile(fullName: 'Sara Ali', gender: Gender.female, age: 30),
      ),
    );
  });

  test('exceptions become failures through the core mapper', () async {
    source.error = const NetworkException('offline');

    expect(
      await repository.getProfile(),
      const Result<Profile>.failure(NetworkFailure('offline')),
    );
  });
}
