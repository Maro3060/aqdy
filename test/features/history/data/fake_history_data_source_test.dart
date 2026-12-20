import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/features/history/data/datasources/fake_history_data_source.dart';
import 'package:aqdy/features/history/domain/entities/history_item.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.utc(2026, 12, 19, 12);
  late FakeHistoryDataSource source;

  setUp(() {
    source = FakeHistoryDataSource(now: now);
  });

  test('returns newest first and pages with next_cursor', () async {
    final first = await source.fetchChats(limit: 2);
    expect(first.items.map((item) => item.chatId), ['chat-1', 'chat-2']);
    expect(first.nextCursor, isNotNull);

    final second = await source.fetchChats(limit: 2, cursor: first.nextCursor);
    expect(second.items.map((item) => item.chatId), ['chat-3', 'chat-4']);
    expect(second.nextCursor, isNotNull);

    final third = await source.fetchChats(limit: 2, cursor: second.nextCursor);
    expect(third.items.map((item) => item.chatId), ['chat-5']);
    expect(third.nextCursor, isNull);
  });

  test('search is case-insensitive on the title', () async {
    final result = await source.fetchChats(query: '  LEASE ');
    expect(result.items.map((item) => item.chatId), ['chat-1']);
  });

  test('risk and type filters match any selected value', () async {
    final byRisk = await source.fetchChats(
      risks: const [HistoryRisk.safe, HistoryRisk.danger],
    );
    expect(byRisk.items.map((item) => item.chatId), [
      'chat-1',
      'chat-3',
      'chat-4',
    ]);

    final byType = await source.fetchChats(
      types: const [HistoryContractType.nda],
    );
    expect(byType.items.map((item) => item.chatId), ['chat-4']);

    final combined = await source.fetchChats(
      risks: const [HistoryRisk.safe],
      types: const [HistoryContractType.service],
    );
    expect(combined.items.map((item) => item.chatId), ['chat-3']);
  });

  test('from/to are inclusive UTC calendar days', () async {
    final sameDay = await source.fetchChats(
      from: DateTime(2026, 12, 18),
      to: DateTime(2026, 12, 18),
    );
    expect(sameDay.items.map((item) => item.chatId), ['chat-2']);

    final range = await source.fetchChats(
      from: DateTime(2026, 12, 15),
      to: DateTime(2026, 12, 18),
    );
    expect(range.items.map((item) => item.chatId), ['chat-2', 'chat-3']);
  });

  test('rejects invalid limit and cursor', () async {
    await expectLater(
      source.fetchChats(limit: 0),
      throwsA(isA<ServerException>()),
    );
    await expectLater(
      source.fetchChats(limit: 51),
      throwsA(isA<ServerException>()),
    );
    await expectLater(
      source.fetchChats(cursor: 'garbled'),
      throwsA(isA<ServerException>()),
    );
  });

  test('delete removes the chat and unknown ids throw not_found', () async {
    await source.deleteChat('chat-1');

    final remaining = await source.fetchChats();
    expect(
      remaining.items.map((item) => item.chatId),
      isNot(contains('chat-1')),
    );
    await expectLater(
      source.deleteChat('chat-1'),
      throwsA(
        isA<ServerException>().having(
          (error) => error.statusCode,
          'statusCode',
          404,
        ),
      ),
    );
  });
}
