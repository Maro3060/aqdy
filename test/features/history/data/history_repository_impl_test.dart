import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/core/error/failures.dart';
import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/history/data/datasources/history_data_source.dart';
import 'package:aqdy/features/history/data/repositories/history_repository_impl.dart';
import 'package:aqdy/features/history/domain/entities/history_item.dart';
import 'package:aqdy/features/history/domain/entities/history_page.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeSource implements HistoryDataSource {
  HistoryPage page = const HistoryPage(items: []);
  Object? fetchError;
  Object? deleteError;
  final fetchCalls = <Map<String, Object?>>[];
  final deleted = <String>[];

  @override
  Future<HistoryPage> fetchChats({
    String? query,
    List<HistoryRisk> risks = const [],
    List<HistoryContractType> types = const [],
    DateTime? from,
    DateTime? to,
    int limit = 20,
    String? cursor,
  }) async {
    fetchCalls.add({
      'query': query,
      'risks': risks,
      'types': types,
      'from': from,
      'to': to,
      'limit': limit,
      'cursor': cursor,
    });
    if (fetchError != null) throw fetchError!;
    return page;
  }

  @override
  Future<void> deleteChat(String chatId) async {
    deleted.add(chatId);
    if (deleteError != null) throw deleteError!;
  }
}

void main() {
  late _FakeSource source;
  late HistoryRepositoryImpl repository;

  setUp(() {
    source = _FakeSource();
    repository = HistoryRepositoryImpl(source, const FailureMapper());
  });

  test('fetchChats returns success and forwards every parameter', () async {
    final page = HistoryPage(
      items: [
        HistoryItem(
          chatId: 'chat-1',
          title: 'Lease',
          riskLevel: HistoryRisk.danger,
          contractType: HistoryContractType.rental,
          updatedAt: DateTime.utc(2026, 12, 19, 10),
        ),
      ],
      nextCursor: 'next',
    );
    source.page = page;
    final from = DateTime(2026, 12, 1);
    final to = DateTime(2026, 12, 18);

    final result = await repository.fetchChats(
      query: 'lease',
      risks: const [HistoryRisk.danger],
      types: const [HistoryContractType.rental],
      from: from,
      to: to,
      limit: 10,
      cursor: 'cursor',
    );

    expect(result, isA<Success<HistoryPage>>());
    expect((result as Success<HistoryPage>).value, page);
    expect(source.fetchCalls.single, {
      'query': 'lease',
      'risks': const [HistoryRisk.danger],
      'types': const [HistoryContractType.rental],
      'from': from,
      'to': to,
      'limit': 10,
      'cursor': 'cursor',
    });
  });

  test('fetchChats maps data-source exceptions to failures', () async {
    source.fetchError = const ServerException('internal');
    final server = await repository.fetchChats();
    expect(server, isA<ResultFailure<HistoryPage>>());
    expect(
      (server as ResultFailure<HistoryPage>).failure,
      isA<ServerFailure>(),
    );

    source.fetchError = const NetworkException('offline');
    final network = await repository.fetchChats();
    expect(network, isA<ResultFailure<HistoryPage>>());
    expect(
      (network as ResultFailure<HistoryPage>).failure,
      isA<NetworkFailure>(),
    );
  });

  test('deleteChat returns success and maps failures', () async {
    final ok = await repository.deleteChat('chat-1');
    expect(ok, isA<Success<void>>());
    expect(source.deleted, ['chat-1']);

    source.deleteError = const ServerException('not_found', statusCode: 404);
    final failed = await repository.deleteChat('chat-2');
    expect(failed, isA<ResultFailure<void>>());
    expect(
      (failed as ResultFailure<void>).failure,
      isA<ServerFailure>().having(
        (failure) => failure.statusCode,
        'statusCode',
        404,
      ),
    );
  });
}
