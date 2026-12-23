import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/features/settings/data/datasources/fake_settings_data_source.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('returns a complete sample profile by default', () async {
    final source = FakeSettingsDataSource();

    final profile = await source.getMe();

    expect(profile.uid, isNotEmpty);
    expect(profile.email, contains('@'));
    expect(profile.fullName, isNotEmpty);
    expect(profile.usage.scansLimit, isNotNull);
    expect(profile.usage.exportsLimit, isNotNull);
  });

  test('updateLocale changes and keeps the locale', () async {
    final source = FakeSettingsDataSource();

    final updated = await source.updateLocale('ar');

    expect(updated.locale, 'ar');
    expect((await source.getMe()).locale, 'ar');
  });

  test('deleteMe removes the profile', () async {
    final source = FakeSettingsDataSource();

    await source.deleteMe();

    expect(
      source.getMe(),
      throwsA(
        isA<ServerException>().having((e) => e.statusCode, 'statusCode', 404),
      ),
    );
  });
}
