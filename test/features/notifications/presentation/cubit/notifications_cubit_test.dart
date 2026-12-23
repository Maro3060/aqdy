import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/core/error/failures.dart';
import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/notifications/data/datasources/fake_notifications_data_source.dart';
import 'package:aqdy/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:aqdy/features/notifications/domain/entities/notification_item.dart';
import 'package:aqdy/features/notifications/domain/notifications_failure.dart';
import 'package:aqdy/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:aqdy/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:aqdy/features/notifications/presentation/cubit/notifications_state.dart';
import 'package:flutter_test/flutter_test.dart';

NotificationItem _item(
  String id, {
  String type = 'analysis_done',
  String? title = 'Lease',
  bool read = false,
  DateTime? createdAt,
}) {
  return NotificationItem(
    notificationId: id,
    type: type,
    chatId: 'chat-$id',
    title: title,
    read: read,
    createdAt: createdAt ?? DateTime.utc(2026, 12, 19, 12),
  );
}

NotificationPage _page(
  List<NotificationItem> items, {
  String? nextCursor,
  int unreadCount = 0,
}) {
  return NotificationPage(
    items: items,
    unreadCount: unreadCount,
    nextCursor: nextCursor,
  );
}

class _TestRepository implements NotificationsRepository {
  _TestRepository({
    this.listHandler,
    this.markReadHandler,
    this.markAllReadHandler,
  });

  Future<Result<NotificationPage>> Function(
    int limit,
    String? cursor,
    NotificationFilter filter,
  )?
  listHandler;
  Future<Result<bool>> Function(String notificationId)? markReadHandler;
  Future<Result<int>> Function()? markAllReadHandler;

  final listCalls = <({String? cursor, NotificationFilter filter})>[];
  final markedRead = <String>[];
  int markAllCalls = 0;

  @override
  Future<Result<NotificationPage>> list({
    required int limit,
    required String? cursor,
    required NotificationFilter filter,
  }) {
    listCalls.add((cursor: cursor, filter: filter));
    final handler = listHandler;
    if (handler != null) return handler(limit, cursor, filter);
    return Future.value(Result.success(_page(const [], unreadCount: 0)));
  }

  @override
  Future<Result<bool>> markRead(String notificationId) {
    markedRead.add(notificationId);
    final handler = markReadHandler;
    if (handler != null) return handler(notificationId);
    return Future.value(const Result.success(true));
  }

  @override
  Future<Result<int>> markAllRead() {
    markAllCalls++;
    final handler = markAllReadHandler;
    if (handler != null) return handler();
    return Future.value(const Result.success(0));
  }
}

void main() {
  group('NotificationsCubit', () {
    late NotificationsCubit cubit;

    setUp(() {
      cubit = NotificationsCubit(
        NotificationsRepositoryImpl(
          FakeNotificationsDataSource(),
          const FailureMapper(),
        ),
      );
    });

    tearDown(() async {
      await cubit.close();
    });

    test('initial state is NotificationsInitial', () {
      expect(cubit.state, isA<NotificationsInitial>());
    });

    test('load emits Loading then Loaded with items', () async {
      final states = <NotificationsState>[];
      final subscription = cubit.stream.listen(states.add);
      addTearDown(subscription.cancel);

      await cubit.load();
      await Future<void>.delayed(Duration.zero);

      expect(states.first, isA<NotificationsLoading>());
      expect(states.last, isA<NotificationsLoaded>());
      final state = cubit.state as NotificationsLoaded;
      expect(state.page.items, isNotEmpty);
      expect(state.filter, equals(NotificationFilter.all));
    });

    test('loadMore appends items without a full-page loading state', () async {
      final first = _page(
        [_item('n-1'), _item('n-2')],
        nextCursor: 'cursor-1',
        unreadCount: 2,
      );
      final second = _page([_item('n-3')], unreadCount: 1);
      final repository = _TestRepository(
        listHandler: (limit, cursor, filter) async =>
            Result.success(cursor == null ? first : second),
      );
      await cubit.close();
      cubit = NotificationsCubit(repository);

      await cubit.load();
      final states = <NotificationsState>[];
      final subscription = cubit.stream.listen(states.add);
      addTearDown(subscription.cancel);

      await cubit.loadMore();

      expect(states.whereType<NotificationsLoading>(), isEmpty);
      expect(states.whereType<NotificationsLoaded>().first.loadingMore, isTrue);
      final state = cubit.state as NotificationsLoaded;
      expect(state.page.items.map((item) => item.notificationId), [
        'n-1',
        'n-2',
        'n-3',
      ]);
      expect(state.loadingMore, isFalse);
      expect(state.loadMoreError, isNull);
      expect(repository.listCalls.map((call) => call.cursor), [
        null,
        'cursor-1',
      ]);
    });

    test('loadMore failure keeps items and sets a retry error', () async {
      var call = 0;
      final repository = _TestRepository(
        listHandler: (limit, cursor, filter) async {
          call++;
          if (call == 1) {
            return Result.success(
              _page([_item('n-1')], nextCursor: 'cursor-1', unreadCount: 1),
            );
          }
          return const Result.failure(NetworkFailure('offline'));
        },
      );
      await cubit.close();
      cubit = NotificationsCubit(repository);

      await cubit.load();
      await cubit.loadMore();

      final state = cubit.state as NotificationsLoaded;
      expect(state.page.items.map((item) => item.notificationId), ['n-1']);
      expect(state.loadingMore, isFalse);
      expect(state.loadMoreError, NotificationsErrorKind.network);
    });

    test('setFilter restarts from page one', () async {
      await cubit.load();
      await cubit.setFilter(NotificationFilter.reminders);

      final state = cubit.state as NotificationsLoaded;
      expect(state.filter, equals(NotificationFilter.reminders));
      for (final item in state.page.items) {
        expect(item.type, 'reminder_due');
      }
    });

    test('failed markRead emits unchanged page and does not throw', () async {
      final originalPage = _page([_item('n-1')], unreadCount: 1);
      final repository = _TestRepository(
        listHandler: (limit, cursor, filter) async =>
            Result.success(originalPage),
        markReadHandler: (_) async =>
            const Result.failure(NetworkFailure('offline')),
      );
      await cubit.close();
      cubit = NotificationsCubit(repository);

      await cubit.load();
      await cubit.markRead('n-1');

      final state = cubit.state;
      expect(state, isA<NotificationsError>());
      final error = state as NotificationsError;
      expect(error.error, NotificationsErrorKind.network);
      expect(error.page, originalPage);
      expect(error.filter, NotificationFilter.all);
      expect(error.page!.items.single.read, isFalse);
    });

    test('markRead success keeps the selected filter', () async {
      final repository = _TestRepository(
        listHandler: (limit, cursor, filter) async => Result.success(
          _page([_item('n-1', type: 'analysis_done')], unreadCount: 1),
        ),
      );
      await cubit.close();
      cubit = NotificationsCubit(repository);

      await cubit.setFilter(NotificationFilter.analyses);
      await cubit.markRead('n-1');

      final state = cubit.state as NotificationsReadSaved;
      expect(state.filter, NotificationFilter.analyses);
      expect(state.page.items.single.read, isTrue);
    });

    test('markAllRead works when the filter hides unread items', () async {
      final repository = _TestRepository(
        listHandler: (limit, cursor, filter) async => Result.success(
          _page([
            _item('r-1', type: 'reminder_due', title: 'Reminder', read: true),
          ], unreadCount: 2),
        ),
      );
      await cubit.close();
      cubit = NotificationsCubit(repository);

      await cubit.setFilter(NotificationFilter.reminders);
      await cubit.markAllRead();

      expect(repository.markAllCalls, 1);
      final state = cubit.state as NotificationsReadSaved;
      expect(state.filter, NotificationFilter.reminders);
      expect(state.page.unreadCount, 0);
      expect(state.page.items.single.read, isTrue);
    });

    test('markAllRead failure keeps the page and maps the error', () async {
      final originalPage = _page([_item('n-1')], unreadCount: 1);
      final repository = _TestRepository(
        listHandler: (limit, cursor, filter) async =>
            Result.success(originalPage),
        markAllReadHandler: () async =>
            const Result.failure(NetworkFailure('offline')),
      );
      await cubit.close();
      cubit = NotificationsCubit(repository);

      await cubit.load();
      await cubit.markAllRead();

      final state = cubit.state as NotificationsError;
      expect(state.error, NotificationsErrorKind.network);
      expect(state.page, originalPage);
    });

    test('refresh reloads from page one', () async {
      await cubit.load();
      await cubit.refresh();

      final state = cubit.state as NotificationsLoaded;
      expect(state.page.nextCursor, isNull);
    });
  });
}
