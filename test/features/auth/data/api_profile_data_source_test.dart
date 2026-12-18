import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/core/network/api_client.dart';
import 'package:aqdy/features/auth/data/datasources/api_profile_data_source.dart';
import 'package:aqdy/features/auth/domain/entities/profile.dart';
import 'package:flutter_test/flutter_test.dart';

/// Records each call and answers with [response] (or throws [error]).
class _FakeApiClient extends Fake implements ApiClient {
  Object? response;
  Object? error;
  final calls = <(String, String, Object?)>[];

  Future<Object?> _answer() async {
    if (error != null) throw error!;
    return response;
  }

  @override
  Future<Object?> get(String path, {Map<String, dynamic>? queryParameters}) {
    calls.add(('GET', path, null));
    return _answer();
  }

  @override
  Future<Object?> put(String path, {Object? data}) {
    calls.add(('PUT', path, data));
    return _answer();
  }
}

const _meJson = {
  'uid': 'uid-1',
  'email': 'user@example.com',
  'full_name': 'Sara Ali',
  'gender': 'female',
  'age': 30,
  'locale': 'en',
  'plan': 'standard',
  'usage': {
    'period': '2026-12',
    'scans': 0,
    'scans_limit': 10,
    'exports': 0,
    'exports_limit': 5,
  },
};

void main() {
  late _FakeApiClient api;
  late ApiProfileDataSource source;

  setUp(() {
    api = _FakeApiClient()..response = _meJson;
    source = ApiProfileDataSource(api);
  });

  test('getMe reads GET /v1/me', () async {
    final profile = await source.getMe();

    expect(api.calls, [('GET', '/v1/me', null)]);
    expect(
      profile,
      const Profile(fullName: 'Sara Ali', gender: Gender.female, age: 30),
    );
  });

  test('getMe reads a new user with empty fields', () async {
    api.response = {..._meJson, 'full_name': null, 'gender': null, 'age': null};

    expect(await source.getMe(), const Profile());
  });

  test('putMe sends only the given fields, in snake_case', () async {
    await source.putMe(fullName: 'Sara Ali', gender: Gender.male);

    final (method, path, body) = api.calls.single;
    expect((method, path), ('PUT', '/v1/me'));
    expect(body, {'full_name': 'Sara Ali', 'gender': 'male'});
  });

  test('putMe sends age and locale and returns the saved profile', () async {
    final profile = await source.putMe(age: 30, locale: 'ar');

    expect(api.calls.single.$3, {'age': 30, 'locale': 'ar'});
    expect(profile.fullName, 'Sara Ali');
  });

  test('server errors pass through', () async {
    api.error = const ServerException('error', statusCode: 400);

    expect(source.putMe(age: 5), throwsA(isA<ServerException>()));
  });

  test('a response that is not a profile is a server error', () async {
    api.response = 'not json';

    expect(source.getMe(), throwsA(isA<ServerException>()));
  });
}
