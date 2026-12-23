import 'dart:async';

import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/core/error/failures.dart';
import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/settings/data/datasources/account_auth.dart';
import 'package:aqdy/features/settings/data/datasources/settings_data_source.dart';
import 'package:aqdy/features/settings/domain/entities/settings_profile.dart';

Failure? failureOf<T>(Result<T> result) => switch (result) {
  ResultFailure(:final failure) => failure,
  _ => null,
};

T? valueOf<T>(Result<T> result) => switch (result) {
  Success(:final value) => value,
  _ => null,
};

const sampleProfile = SettingsProfile(
  uid: 'uid-1',
  email: 'sarah@example.com',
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

class FakeSettingsDataSource implements SettingsDataSource {
  FakeSettingsDataSource({SettingsProfile? initialProfile})
    : profile = initialProfile ?? sampleProfile;

  SettingsProfile? profile;

  Object? getError;
  Object? updateError;
  Object? deleteError;

  /// When set, `getMe` waits for this gate before answering.
  Completer<void>? getGate;

  /// When set, `updateLocale` waits for this gate before answering.
  Completer<void>? updateGate;
  final calls = <String>[];

  @override
  Future<SettingsProfile> getMe() async {
    calls.add('getMe');
    final gate = getGate;
    if (gate != null) await gate.future;
    if (getError != null) throw getError!;
    final current = profile;
    if (current == null) {
      throw const ServerException('not_found', statusCode: 404);
    }
    return current;
  }

  @override
  Future<SettingsProfile> updateLocale(String locale) async {
    calls.add('updateLocale:$locale');
    final gate = updateGate;
    if (gate != null) await gate.future;
    if (updateError != null) throw updateError!;
    final current = profile ?? sampleProfile;
    return profile = current.copyWith(locale: locale);
  }

  @override
  Future<void> deleteMe() async {
    calls.add('deleteMe');
    if (deleteError != null) throw deleteError!;
    profile = null;
  }
}

class FakeAccountAuth implements AccountAuth {
  Object? signOutError;
  Object? deleteError;
  bool signedInRecently = true;
  final calls = <String>[];

  @override
  Future<void> signOut() async {
    calls.add('signOut');
    if (signOutError != null) throw signOutError!;
  }

  @override
  Future<bool> isSignedInRecently({
    Duration within = const Duration(minutes: 5),
  }) async {
    calls.add('isSignedInRecently');
    return signedInRecently;
  }

  @override
  Future<void> deleteAccount() async {
    calls.add('deleteAccount');
    if (deleteError != null) throw deleteError!;
  }
}
