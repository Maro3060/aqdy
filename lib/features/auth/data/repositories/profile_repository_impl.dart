import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/auth/data/datasources/profile_data_source.dart';
import 'package:aqdy/features/auth/domain/entities/profile.dart';
import 'package:aqdy/features/auth/domain/repositories/profile_repository.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  const ProfileRepositoryImpl(this._source, this._mapper);

  final ProfileDataSource _source;
  final FailureMapper _mapper;

  @override
  Future<Result<Profile>> getProfile() => _guard(_source.getMe);

  @override
  Future<Result<Profile>> updateProfile({
    String? fullName,
    Gender? gender,
    int? age,
    String? locale,
  }) => _guard(
    () => _source.putMe(
      fullName: fullName,
      gender: gender,
      age: age,
      locale: locale,
    ),
  );

  Future<Result<Profile>> _guard(Future<Profile> Function() call) async {
    try {
      return Result.success(await call());
    } catch (e) {
      return Result.failure(_mapper.map(e));
    }
  }
}
