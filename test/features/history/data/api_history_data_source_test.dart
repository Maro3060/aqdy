import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/core/network/api_client.dart';
import 'package:aqdy/features/history/data/datasources/api_history_data_source.dart';
import 'package:aqdy/features/history/domain/entities/history_item.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeApiClient extends Fake implements ApiClient {
  Object? response;
  Object? error;
  final calls =
      <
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
  Future<Object?> delete(String path, {Object? data}) {
    calls.add((method: 'DELETE', path: path, query: null, data: data));
    return _answer();
  }
}

void main() {
  late _FakeApiClient api;
  late ApiHistoryDataSource source;

  setUp(() {
    api = _FakeApiClient();
    source = ApiHistoryDataSource(api);
  });

  test('fetchChats parses items and next_cursor from GET /v1/chats', () async {
    api.response = {
      'items': [
        {
          'chat_id': 'chat-1',
          'title': 'Commercial Lease',
          'risk_level': 'danger',
          'contract_type': 'rental',
          'updated_at': '2026-12-17T10:00:00Z',
        },
        {
          'chat_id': 'chat-2',
          'title': null,
          'risk_level': null,
          'contract_type': null,
          'updated_at': '2026-12-16T09:30:00Z',
        },
      ],
      'next_cursor': 'cursor-2',
    };

    final page = await source.fetchChats();

    final call = api.calls.single;
    expect((call.method, call.path), ('GET', '/v1/chats'));
    expect(call.query, {'limit': 20});
    expect(page.nextCursor, 'cursor-2');
    expect(page.items, [
      HistoryItem(
        chatId: 'chat-1',
        title: 'Commercial Lease',
        riskLevel: HistoryRisk.danger,
        contractType: HistoryContractType.rental,
        updatedAt: DateTime.utc(2026, 12, 17, 10),
      ),
      HistoryItem(
        chatId: 'chat-2',
        updatedAt: DateTime.utc(2026, 12, 16, 9, 30),
      ),
    ]);
  });

  test(
    'fetchChats sends q, repeated risk/type, UTC days, limit and cursor',
    () async {
      api.response = {'items': [], 'next_cursor': null};

      await source.fetchChats(
        query: '  lease  ',
        risks: const [HistoryRisk.safe, HistoryRisk.danger],
        types: const [HistoryContractType.rental, HistoryContractType.nda],
        from: DateTime(2026, 12, 1, 23, 59),
        to: DateTime(2026, 12, 18),
        limit: 10,
        cursor: 'abc',
      );

      expect(api.calls.single.query, {
        'q': 'lease',
        'risk': ['safe', 'danger'],
        'type': ['rental', 'nda'],
        'from': '2026-12-01',
        'to': '2026-12-18',
        'limit': 10,
        'cursor': 'abc',
      });
    },
  );

  test(
    'fetchChats omits blank q and handles unknown/null values safely',
    () async {
      api.response = {
        'items': [
          {
            'chat_id': 'chat-1',
            'title': '',
            'risk_level': 'critical',
            'contract_type': 'lease',
            'updated_at': '2026-12-17T10:00:00Z',
          },
        ],
        'next_cursor': '',
      };

      final page = await source.fetchChats(query: '   ');

      expect(api.calls.single.query, {'limit': 20});
      expect(page.nextCursor, isNull);
      expect(page.items.single.title, isNull);
      expect(page.items.single.riskLevel, isNull);
      expect(page.items.single.contractType, isNull);
    },
  );

  test('fetchChats rejects malformed responses', () async {
    for (final response in <Object?>[
      'not json',
      <String, dynamic>{},
      {
        'items': ['not a map'],
      },
      {
        'items': [
          {'title': 'No id', 'updated_at': '2026-12-17T10:00:00Z'},
        ],
      },
      {
        'items': [
          {'chat_id': 'chat-1', 'updated_at': 'not a date'},
        ],
      },
    ]) {
      api.response = response;
      await expectLater(source.fetchChats(), throwsA(isA<ServerException>()));
    }
  });

  test('deleteChat calls DELETE /v1/chats/{id} with an encoded id', () async {
    await source.deleteChat('a b/c');

    final call = api.calls.single;
    expect(call.method, 'DELETE');
    expect(call.path, '/v1/chats/a%20b%2Fc');
  });

  test('deleteChat passes endpoint exceptions through', () async {
    api.error = const ServerException('not_found', statusCode: 404);

    await expectLater(
      source.deleteChat('missing'),
      throwsA(isA<ServerException>()),
    );
  });
}
