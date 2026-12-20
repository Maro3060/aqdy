import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/core/network/api_client.dart';
import 'package:aqdy/features/settings/data/datasources/api_settings_data_source.dart';
import 'package:aqdy/features/settings/domain/entities/settings_profile.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeApiClient implements ApiClient {
  Object? response;
  Object? deleteResponse;
  Object? getError;
  final calls = <String>[];

  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    calls.add('GET $path');
    if (getError != null) throw getError!;
    return response;
  }

  @override
  Future<Object?> put(String path, {Object? data}) async {
    calls.add('PUT $path $data');
    return response;
  }

  @override
  Future<Object?> patch(String path, {Object? data}) async {
    calls.add('PATCH $path $data');
    return response;
  }

  @override
  Future<Object?> post(String path, {Object? data}) async {
    calls.add('POST $path $data');
    return response;
  }

  @override
  Future<Object?> delete(String path, {Object? data}) async {
    calls.add('DELETE $path');
    return deleteResponse;
  }
}

Map<String, dynamic> _json({
  String plan = 'standard',
  int? scansLimit = 10,
  int? exportsLimit = 5,
  String? fullName = 'Sarah Al-Mansoor',
}) => {
  'uid': 'uid-1',
  'email': 'sarah@example.com',
  'full_name': fullName,
  'gender': 'female',
  'age': 30,
  'locale': 'en',
  'plan': plan,
  'usage': {
    'period': '2026-12',
    'scans': 3,
    'scans_limit': scansLimit,
    'exports': 1,
    'exports_limit': exportsLimit,
  },
};

void main() {
  late _FakeApiClient api;
  late ApiSettingsDataSource source;

  setUp(() {
    api = _FakeApiClient();
    source = ApiSettingsDataSource(api);
  });

  test('getMe reads GET /v1/me into a profile', () async {
    api.response = _json();

    final profile = await source.getMe();

    expect(api.calls, ['GET /v1/me']);
    expect(profile.uid, 'uid-1');
    expect(profile.email, 'sarah@example.com');
    expect(profile.fullName, 'Sarah Al-Mansoor');
    expect(profile.gender, 'female');
    expect(profile.age, 30);
    expect(profile.locale, 'en');
    expect(profile.plan, PlanTier.standard);
    expect(profile.usage.scans, 3);
    expect(profile.usage.scansLimit, 10);
    expect(profile.usage.exports, 1);
    expect(profile.usage.exportsLimit, 5);
  });

  test('parses Pro with unlimited usage and a missing full name', () async {
    api.response = _json(
      plan: 'pro',
      scansLimit: null,
      exportsLimit: null,
      fullName: null,
    );

    final profile = await source.getMe();

    expect(profile.plan, PlanTier.pro);
    expect(profile.fullName, isNull);
    expect(profile.usage.unlimitedScans, isTrue);
    expect(profile.usage.unlimitedExports, isTrue);
  });

  test('updateLocale sends PUT /v1/me with only locale', () async {
    api.response = _json()..['locale'] = 'ar';

    final profile = await source.updateLocale('ar');

    expect(api.calls, ['PUT /v1/me {locale: ar}']);
    expect(profile.locale, 'ar');
  });

  test('deleteMe sends DELETE /v1/me', () async {
    await source.deleteMe();

    expect(api.calls, ['DELETE /v1/me']);
  });

  test('an invalid response throws ServerException', () async {
    api.response = 'not a map';

    expect(source.getMe(), throwsA(isA<ServerException>()));
  });

  test('a missing usage object throws ServerException', () async {
    api.response = _json()..remove('usage');

    expect(source.getMe(), throwsA(isA<ServerException>()));
  });

  test('an unknown gender and plan fall back safely', () async {
    api.response = _json(plan: 'gold')..['gender'] = 'other';

    final profile = await source.getMe();

    expect(profile.gender, 'other');
    expect(profile.plan, PlanTier.standard);
  });
}
