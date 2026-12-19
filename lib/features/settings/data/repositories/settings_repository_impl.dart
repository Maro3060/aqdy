import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/settings/data/datasources/account_auth.dart';
import 'package:aqdy/features/settings/data/datasources/settings_data_source.dart';
import 'package:aqdy/features/settings/domain/entities/settings_profile.dart';
import 'package:aqdy/features/settings/domain/repositories/settings_repository.dart';
import 'package:aqdy/features/settings/domain/settings_failure.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  const SettingsRepositoryImpl(this._source, this._account, this._mapper);

  final SettingsDataSource _source;
  final AccountAuth _account;
  final FailureMapper _mapper;

  @override
  Future<Result<SettingsProfile>> getProfile() => _guard(_source.getMe);

  @override
  Future<Result<SettingsProfile>> updateLocale(String locale) =>
      _guard(() => _source.updateLocale(locale));

  @override
  Future<Result<void>> deleteAccount() async {
    try {
      final recent = await _account.isSignedInRecently();
      if (!recent) {
        return const Result.failure(
          SettingsFailure(SettingsErrorCode.reauthRequired),
        );
      }
      await _source.deleteMe();
      await _account.deleteAccount();
      return const Result.success(null);
    } on FirebaseAuthException catch (e) {
      return Result.failure(
        SettingsFailure(
          e.code == 'requires-recent-login'
              ? SettingsErrorCode.reauthRequired
              : SettingsErrorCode.unknown,
        ),
      );
    } catch (e) {
      return Result.failure(
        SettingsFailure(settingsErrorCodeOf(_mapper.map(e))),
      );
    }
  }

  @override
  Future<Result<void>> signOut() async {
    try {
      await _account.signOut();
      return const Result.success(null);
    } catch (e) {
      return Result.failure(
        SettingsFailure(settingsErrorCodeOf(_mapper.map(e))),
      );
    }
  }

  Future<Result<T>> _guard<T>(Future<T> Function() call) async {
    try {
      return Result.success(await call());
    } catch (e) {
      return Result.failure(
        SettingsFailure(settingsErrorCodeOf(_mapper.map(e))),
      );
    }
  }
}
