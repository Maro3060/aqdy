import 'dart:async';

import 'package:aqdy/core/error/failures.dart';
import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/history/domain/entities/history_item.dart';
import 'package:aqdy/features/history/domain/entities/history_page.dart';
import 'package:aqdy/features/history/domain/repositories/history_repository.dart';
import 'package:aqdy/features/history/presentation/cubit/history_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakeHistoryRepository repo;
  late HistoryCubit cubit;

  setUp(() {
    repo = FakeHistoryRepository();
    cubit = HistoryCubit(
      repo,
      searchDebounce: const Duration(milliseconds: 10),
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  test('ensureLoaded fetches page one once and stores items/cursor', () async {
    final item = testHistoryItem('chat-1');
    repo.page = HistoryPage(items: [item], nextCursor: 'next');

    await cubit.ensureLoaded();

    expect(cubit.state.items, [item]);
    expect(cubit.state.nextCursor, 'next');
    expect(cubit.state.isLoading, isFalse);
    expect(cubit.state.isLoadingMore, isFalse);
    expect(cubit.state.loadError, isNull);
    expect(repo.requests.single.limit, 20);
    expect(repo.requests.single.query, '');
    expect(repo.requests.single.cursor, isNull);

    await cubit.ensureLoaded();
    expect(repo.requests.length, 1);
  });

  test('load error is mapped and reload recovers', () async {
    final item = testHistoryItem('chat-1');
    var calls = 0;
    repo.onFetch = (_) async {
      calls++;
      if (calls == 1) {
        return const Result<HistoryPage>.failure(NetworkFailure('offline'));
      }
      return Result<HistoryPage>.success(HistoryPage(items: [item]));
    };

    await cubit.ensureLoaded();
    expect(cubit.state.items, isEmpty);
    expect(cubit.state.loadError, HistoryErrorCode.network);
    expect(cubit.state.isLoading, isFalse);

    await cubit.reload();
    expect(cubit.state.loadError, isNull);
    expect(cubit.state.items, [item]);
    expect(calls, 2);
  });

  test('setQuery trims, debounces and fetches page one', () async {
    await cubit.ensureLoaded();

    cubit.setQuery('  lease  ');
    expect(cubit.state.filter.query, 'lease');
    expect(repo.requests.length, 1);

    await Future<void>.delayed(const Duration(milliseconds: 30));

    expect(repo.requests.length, 2);
    expect(repo.requests.last.query, 'lease');
    expect(repo.requests.last.cursor, isNull);

    // The same trimmed query does not trigger another request.
    cubit.setQuery('lease ');
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(repo.requests.length, 2);
  });

  test('stale response from an older request is ignored', () async {
    final oldItem = testHistoryItem('old');
    final newItem = testHistoryItem('new');
    final first = Completer<Result<HistoryPage>>();
    repo.onFetch = (request) {
      if (repo.requests.length == 1) return first.future;
      return Future.value(
        Result<HistoryPage>.success(HistoryPage(items: [newItem])),
      );
    };

    final initialLoad = cubit.ensureLoaded();
    await cubit.toggleRisk(HistoryRisk.safe);
    expect(cubit.state.items, [newItem]);

    first.complete(Result<HistoryPage>.success(HistoryPage(items: [oldItem])));
    await initialLoad;
    expect(cubit.state.items, [newItem]);
    expect(cubit.state.filter.risks, [HistoryRisk.safe]);
  });

  test('toggleRisk multi-selects, sorts and reloads immediately', () async {
    final item = testHistoryItem('chat-1');
    repo.page = HistoryPage(items: [item]);
    await cubit.ensureLoaded();

    await cubit.toggleRisk(HistoryRisk.safe);
    expect(cubit.state.filter.risks, [HistoryRisk.safe]);
    expect(repo.requests.last.risks, [HistoryRisk.safe]);

    await cubit.toggleRisk(HistoryRisk.danger);
    expect(cubit.state.filter.risks, [HistoryRisk.safe, HistoryRisk.danger]);
    expect(repo.requests.last.risks, [HistoryRisk.safe, HistoryRisk.danger]);

    await cubit.toggleRisk(HistoryRisk.safe);
    expect(cubit.state.filter.risks, [HistoryRisk.danger]);
    expect(repo.requests.last.risks, [HistoryRisk.danger]);
  });

  test('setTypes deduplicates, sorts and reloads immediately', () async {
    await cubit.ensureLoaded();

    await cubit.setTypes([
      HistoryContractType.nda,
      HistoryContractType.rental,
      HistoryContractType.nda,
    ]);

    expect(cubit.state.filter.types, [
      HistoryContractType.rental,
      HistoryContractType.nda,
    ]);
    expect(repo.requests.last.types, [
      HistoryContractType.rental,
      HistoryContractType.nda,
    ]);
  });

  test(
    'setDateRange normalizes days and clearDateRange empties them',
    () async {
      await cubit.ensureLoaded();

      await cubit.setDateRange(
        DateTime(2026, 12, 18, 15, 30),
        DateTime(2026, 12, 10, 8),
      );

      expect(cubit.state.filter.from, DateTime(2026, 12, 10));
      expect(cubit.state.filter.to, DateTime(2026, 12, 18));
      expect(repo.requests.last.from, DateTime(2026, 12, 10));
      expect(repo.requests.last.to, DateTime(2026, 12, 18));

      await cubit.clearDateRange();
      expect(cubit.state.filter.from, isNull);
      expect(cubit.state.filter.to, isNull);
      expect(repo.requests.last.from, isNull);
      expect(repo.requests.last.to, isNull);
    },
  );

  test('loadMore appends the next page and stops at the end', () async {
    final firstItem = testHistoryItem('chat-1');
    final secondItem = testHistoryItem('chat-2');
    repo.page = HistoryPage(items: [firstItem], nextCursor: 'cursor-1');
    await cubit.ensureLoaded();

    repo.page = HistoryPage(items: [secondItem]);
    await cubit.loadMore();

    expect(cubit.state.items, [firstItem, secondItem]);
    expect(cubit.state.nextCursor, isNull);
    expect(cubit.state.isLoadingMore, isFalse);
    expect(repo.requests.last.cursor, 'cursor-1');

    await cubit.loadMore();
    expect(repo.requests.length, 2);
  });

  test('loadMore failure keeps the page and can be retried', () async {
    final firstItem = testHistoryItem('chat-1');
    final secondItem = testHistoryItem('chat-2');
    var calls = 0;
    repo.onFetch = (_) async {
      calls++;
      if (calls == 1) {
        return Result<HistoryPage>.success(
          HistoryPage(items: [firstItem], nextCursor: 'cursor-1'),
        );
      }
      if (calls == 2) {
        return const Result<HistoryPage>.failure(NetworkFailure('offline'));
      }
      return Result<HistoryPage>.success(HistoryPage(items: [secondItem]));
    };

    await cubit.ensureLoaded();
    await cubit.loadMore();

    expect(cubit.state.loadMoreError, HistoryErrorCode.network);
    expect(cubit.state.items, [firstItem]);
    expect(cubit.state.nextCursor, 'cursor-1');
    expect(cubit.state.isLoadingMore, isFalse);

    await cubit.loadMore();
    expect(cubit.state.loadMoreError, isNull);
    expect(cubit.state.items, [firstItem, secondItem]);
    expect(cubit.state.nextCursor, isNull);
  });

  test('deleteChat removes on success and reports failure', () async {
    final firstItem = testHistoryItem('chat-1');
    final secondItem = testHistoryItem('chat-2');
    repo.page = HistoryPage(items: [firstItem, secondItem]);
    await cubit.ensureLoaded();

    expect(await cubit.deleteChat('chat-1'), isTrue);
    expect(cubit.state.items, [secondItem]);
    expect(repo.deleted, ['chat-1']);

    repo.onDelete = (_) async =>
        const Result<void>.failure(NetworkFailure('offline'));
    expect(await cubit.deleteChat('chat-2'), isFalse);
    expect(cubit.state.items, [secondItem]);
    expect(cubit.state.deleteError, HistoryErrorCode.network);

    cubit.clearDeleteError();
    expect(cubit.state.deleteError, isNull);
  });

  test('filter changes clear the old page and reset cursor', () async {
    final firstItem = testHistoryItem('chat-1');
    final secondItem = testHistoryItem('chat-2');
    repo.page = HistoryPage(items: [firstItem], nextCursor: 'cursor-1');
    await cubit.ensureLoaded();

    final pending = Completer<Result<HistoryPage>>();
    repo.onFetch = (_) => pending.future;
    final future = cubit.toggleRisk(HistoryRisk.danger);

    expect(cubit.state.items, isEmpty);
    expect(cubit.state.nextCursor, isNull);
    expect(cubit.state.isLoading, isTrue);
    expect(cubit.state.filter.risks, [HistoryRisk.danger]);

    pending.complete(
      Result<HistoryPage>.success(HistoryPage(items: [secondItem])),
    );
    await future;

    expect(cubit.state.isLoading, isFalse);
    expect(cubit.state.items, [secondItem]);
    expect(repo.requests.last.cursor, isNull);
  });
}
