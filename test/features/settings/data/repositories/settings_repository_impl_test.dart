import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:aqdy/features/settings/domain/settings_failure.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakeSettingsDataSource source;
  late FakeAccountAuth account;
  late SettingsRepositoryImpl repository;

  setUp(() {
    source = FakeSettingsDataSource();
    account = FakeAccountAuth();
    repository = SettingsRepositoryImpl(
      source,
      account,
      const FailureMapper(),
    );
  });

  test('getProfile returns the source profile', () async {
    final result = await repository.getProfile();

    expect(valueOf(result), sampleProfile);
    expect(source.calls, ['getMe']);
  });

  test('getProfile maps network errors', () async {
    source.getError = const NetworkException('offline');

    final result = await repository.getProfile();

    expect(
      failureOf(result),
      const SettingsFailure(SettingsErrorCode.network),
    );
  });

  test('updateLocale calls the source and returns the update', () async {
    final result = await repository.updateLocale('ar');

    expect(source.calls, ['updateLocale:ar']);
    expect(valueOf(result)?.locale, 'ar');
  });

  test('deleteAccount deletes backend data before the account', () async {
    final result = await repository.deleteAccount();

    expect(result, isA<Success<void>>());
    expect(source.calls, ['deleteMe']);
    expect(account.calls, ['deleteAccount']);
  });

  test('deleteAccount stops if deleting backend data fails', () async {
    source.deleteError = const NetworkException('offline');

    final result = await repository.deleteAccount();

    expect(
      failureOf(result),
      const SettingsFailure(SettingsErrorCode.network),
    );
    expect(account.calls, isEmpty);
  });

  test('deleteAccount reports reauthentication required', () async {
    account.deleteError = FirebaseAuthException(
      code: 'requires-recent-login',
      message: 'login again',
    );

    final result = await repository.deleteAccount();

    expect(
      failureOf(result),
      const SettingsFailure(SettingsErrorCode.reauthRequired),
    );
  });

  test('deleteAccount maps other account errors to unknown', () async {
    account.deleteError = StateError('boom');

    final result = await repository.deleteAccount();

    expect(
      failureOf(result),
      const SettingsFailure(SettingsErrorCode.unknown),
    );
  });

  test('signOut calls the account auth', () async {
    final result = await repository.signOut();

    expect(result, isA<Success<void>>());
    expect(account.calls, ['signOut']);
  });

  test('signOut maps network errors', () async {
    account.signOutError = const NetworkException('offline');

    final result = await repository.signOut();

    expect(
      failureOf(result),
      const SettingsFailure(SettingsErrorCode.network),
    );
  });
}
