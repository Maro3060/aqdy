import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/core/network/api_client.dart';
import 'package:aqdy/features/notifications/data/datasources/api_notifications_data_source.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeApiClient extends Fake implements ApiClient {
  Object? response;
  Object? error;
  final calls = <
    ({
      String method,
      String path,
      Map<String, dynamic>? query,
      Object? data,
    })
  >[];

  Future<Object?> _answer() async {
    if (error != null) throw error!;
    return response;
  }

  @override
  Future<Object?> get(String path, {Map<String, dynamic>? queryParameters}) {
    calls.add((method: 'GET', path: path, query: queryParameters, data: null));
    return _answer();
  }

  @override
  Future<Object?> post(String path, {Object? data}) {
    calls.add((method: 'POST', path: path, query: null, data: data));
    return _answer();
  }
}

void main() {
  late _FakeApiClient api;
  late ApiNotificationsDataSource source;

  setUp(() {
    api = _FakeApiClient();
    source = ApiNotificationsDataSource(api);
  });

  test('list returns items and next_cursor from GET /v1/notifications', () async {
    api.response = {
      'items': [
        {
          'notification_id': 'n-1',
          'type': 'analysis_done',
          'chat_id': 'chat-1',
          'title': 'Lease Agreement',
          'read': false,
          'created_at': '2026-12-19T12:00:00Z',
        },
        {
          'notification_id': 'n-2',
          'type': 'analysis_failed',
          'chat_id': 'chat-2',
          'title': null,
          'read': false,
          'created_at': '2026-12-19T11:00:00Z',
        },
      ],
      'unread_count': 2,
      'next_cursor': 'cursor-2',
    };

    final result = await source.list(limit: 20, cursor: null);

    final call = api.calls.single;
    expect((call.method, call.path), ('GET', '/v1/notifications'));
    expect(call.query, {'limit': 20});
    expect(result['items'], hasLength(2));
    expect(result['unread_count'], 2);
    expect(result['next_cursor'], 'cursor-2');
  });

  test('list sends limit and cursor', () async {
    api.response = {'items': [], 'unread_count': 0, 'next_cursor': null};

    await source.list(limit: 10, cursor: 'abc');

    expect(api.calls.single.query, {'limit': 10, 'cursor': 'abc'});
  });

  test('list omits cursor when null', () async {
    api.response = {'items': [], 'unread_count': 0, 'next_cursor': null};

    await source.list(limit: 50, cursor: null);

    expect(api.calls.single.query, {'limit': 50});
  });

  test('list rejects malformed responses', () async {
    for (final response in <Object?>[
      'not json',
      <String, dynamic>{},
      {'items': 'not a list'},
    ]) {
      api.response = response;
      await expectLater(
        source.list(limit: 20, cursor: null),
        throwsA(isA<ServerException>()),
      );
    }
  });

  test('markRead calls POST /v1/notifications/{id}/read', () async {
    api.response = null;

    await source.markRead('n-1');

    final call = api.calls.single;
    expect(call.method, 'POST');
    expect(call.path, '/v1/notifications/n-1/read');
  });

  test('markRead encodes notification id', () async {
    api.response = null;

    await source.markRead('a b/c');

    final call = api.calls.single;
    expect(call.method, 'POST');
    expect(call.path, '/v1/notifications/a%20b%2Fc/read');
  });

  test('markRead passes endpoint exceptions through', () async {
    api.error = const ServerException('not_found', statusCode: 404);

    await expectLater(
      source.markRead('missing'),
      throwsA(isA<ServerException>()),
    );
  });

  test('markAllRead calls POST /v1/notifications/read-all', () async {
    api.response = null;

    await source.markAllRead();

    final call = api.calls.single;
    expect(call.method, 'POST');
    expect(call.path, '/v1/notifications/read-all');
  });

  test('markAllRead passes endpoint exceptions through', () async {
    api.error = const ServerException('internal');

    await expectLater(
      source.markAllRead(),
      throwsA(isA<ServerException>()),
    );
  });
}
