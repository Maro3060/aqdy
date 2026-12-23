import 'dart:async';

import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:aqdy/features/settings/domain/entities/settings_profile.dart';
import 'package:aqdy/features/settings/domain/settings_failure.dart';
import 'package:aqdy/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:aqdy/features/settings/presentation/cubit/settings_state.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/collect.dart';
import '../../helpers/fakes.dart';

void main() {
  late FakeSettingsDataSource source;
  late FakeAccountAuth account;
  late SettingsCubit cubit;

  setUp(() {
    source = FakeSettingsDataSource();
    account = FakeAccountAuth();
    cubit = SettingsCubit(
      SettingsRepositoryImpl(source, account, const FailureMapper()),
    );
  });

  tearDown(() => cubit.close());

  test('starts initial without a profile', () {
    expect(cubit.state, const SettingsState());
    expect(cubit.state.status, SettingsStatus.initial);
    expect(cubit.state.profile, isNull);
  });

  test('loadIfNeeded loads once', () async {
    await cubit.loadIfNeeded();
    await cubit.loadIfNeeded();

    expect(source.calls, ['getMe']);
    expect(cubit.state.status, SettingsStatus.loaded);
    expect(cubit.state.profile, sampleProfile);
  });

  test('load emits loading then the profile', () async {
    final states = await collect(cubit, cubit.load);

    expect(states, [
      const SettingsState(status: SettingsStatus.loading),
      const SettingsState(
        status: SettingsStatus.loaded,
        profile: sampleProfile,
      ),
    ]);
  });

  test('load failure shows the network error and retry loads again', () async {
    source.getError = const NetworkException('offline');

    await cubit.load();

    expect(cubit.state.status, SettingsStatus.failure);
    expect(cubit.state.loadError, SettingsErrorCode.network);
    expect(cubit.state.profile, isNull);

    source.getError = null;
    await cubit.retry();

    expect(cubit.state.status, SettingsStatus.loaded);
    expect(cubit.state.loadError, isNull);
    expect(cubit.state.profile, sampleProfile);
  });

  test('load failure maps other errors to unknown', () async {
    source.getError = StateError('boom');

    await cubit.load();

    expect(cubit.state.loadError, SettingsErrorCode.unknown);
  });

  test('updateLocale sends the locale and updates the profile', () async {
    await cubit.load();

    final ok = await cubit.updateLocale('ar');

    expect(ok, isTrue);
    expect(source.calls, ['getMe', 'updateLocale:ar']);
    expect(cubit.state.profile?.locale, 'ar');
    expect(cubit.state.busyAction, isNull);
    expect(cubit.state.actionError, isNull);
  });

  test('updateLocale failure sets a clearable action error', () async {
    await cubit.load();
    source.updateError = const NetworkException('offline');

    final ok = await cubit.updateLocale('ar');

    expect(ok, isFalse);
    expect(cubit.state.actionError, SettingsErrorCode.network);
    expect(cubit.state.profile?.locale, 'en');

    cubit.clearActionError();

    expect(cubit.state.actionError, isNull);
  });

  test('deleteAccount deletes the backend data then the account', () async {
    await cubit.load();

    final ok = await cubit.deleteAccount();

    expect(ok, isTrue);
    expect(source.calls, ['getMe', 'deleteMe']);
    expect(account.calls, ['isSignedInRecently', 'deleteAccount']);
    expect(cubit.state.profile, isNull);
    expect(cubit.state.actionError, isNull);
  });

  test('deleteAccount reports reauthentication required', () async {
    await cubit.load();
    account.deleteError = FirebaseAuthException(
      code: 'requires-recent-login',
      message: 'login again',
    );

    final ok = await cubit.deleteAccount();

    expect(ok, isFalse);
    expect(cubit.state.actionError, SettingsErrorCode.reauthRequired);
    expect(cubit.state.profile, sampleProfile);
  });

  test('deleteAccount reports network failure from the backend', () async {
    await cubit.load();
    source.deleteError = const NetworkException('offline');

    final ok = await cubit.deleteAccount();

    expect(ok, isFalse);
    expect(cubit.state.actionError, SettingsErrorCode.network);
    expect(account.calls, ['isSignedInRecently']);
  });

  test('signOut signs the account out and clears the profile', () async {
    await cubit.load();

    final ok = await cubit.signOut();

    expect(ok, isTrue);
    expect(account.calls, ['signOut']);
    expect(cubit.state, const SettingsState());
  });

  test('reset clears a loaded profile and allows loading again', () async {
    await cubit.load();

    cubit.reset();

    expect(cubit.state, const SettingsState());
    await cubit.loadIfNeeded();
    expect(source.calls, ['getMe', 'getMe']);
    expect(cubit.state.profile, sampleProfile);
  });

  test('reset ignores a load that finishes afterwards', () async {
    final gate = source.getGate = Completer<void>();

    final loading = cubit.load();
    cubit.reset();
    gate.complete();
    await loading;

    expect(cubit.state, const SettingsState());
  });

  test('load waits for a pending locale update before re-reading', () async {
    await cubit.load();
    final gate = source.updateGate = Completer<void>();
    final updating = cubit.updateLocale('ar');
    expect(cubit.state.busyAction, SettingsAction.updateLocale);

    final loading = cubit.load();
    await Future<void>.delayed(Duration.zero);

    expect(source.calls, ['getMe', 'updateLocale:ar']);
    expect(cubit.state.busyAction, SettingsAction.updateLocale);

    source.updateGate = null;
    gate.complete();
    expect(await updating, isTrue);
    await loading;

    expect(source.calls, ['getMe', 'updateLocale:ar', 'getMe']);
    expect(cubit.state.profile?.locale, 'ar');
    expect(cubit.state.busyAction, isNull);
    expect(cubit.state.status, SettingsStatus.loaded);
  });

  test('reset ignores a locale update that finishes afterwards', () async {
    await cubit.load();
    final gate = source.updateGate = Completer<void>();
    final updating = cubit.updateLocale('ar');

    cubit.reset();
    gate.complete();

    expect(await updating, isFalse);
    expect(cubit.state, const SettingsState());
  });

  test('signOut failure sets an action error', () async {
    await cubit.load();
    account.signOutError = StateError('boom');

    final ok = await cubit.signOut();

    expect(ok, isFalse);
    expect(cubit.state.actionError, SettingsErrorCode.unknown);
  });

  test('a new action clears the previous action error', () async {
    await cubit.load();
    source.updateError = const NetworkException('offline');
    await cubit.updateLocale('ar');
    expect(cubit.state.actionError, SettingsErrorCode.network);

    source.updateError = null;
    final states = await collect(cubit, () => cubit.updateLocale('ar'));

    expect(states.first.actionError, isNull);
    expect(cubit.state.actionError, isNull);
  });

  test('profile copyWith keeps the same profile when fields are omitted', () {
    expect(sampleProfile.copyWith(), sampleProfile);
    expect(sampleProfile.copyWith(fullName: 'New Name').fullName, 'New Name');
    expect(sampleProfile.usage.unlimitedExports, isFalse);
  });

  test('profile displayName and initials handle missing names', () {
    const anonymous = SettingsProfile(
      uid: 'uid-2',
      email: 'person@example.com',
      usage: Usage(period: '2026-12', scans: 0, exports: 0),
    );

    expect(anonymous.displayName, 'person@example.com');
    expect(anonymous.initials, 'P');
  });
}
