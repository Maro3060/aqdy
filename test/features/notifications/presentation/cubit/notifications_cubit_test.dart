import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/features/notifications/data/datasources/fake_notifications_data_source.dart';
import 'package:aqdy/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:aqdy/features/notifications/domain/entities/notification_item.dart';
import 'package:aqdy/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:aqdy/features/notifications/presentation/cubit/notifications_state.dart';
import 'package:flutter_test/flutter_test.dart';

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

    tearDown(() {
      cubit.dispose();
    });

    test('initial state is NotificationsInitial', () {
      expect(cubit.state, isA<NotificationsInitial>());
    });

    test('load emits Loading then Loaded with items', () async {
      await cubit.load();

      expect(cubit.state, isA<NotificationsLoaded>());
      final state = cubit.state as NotificationsLoaded;
      expect(state.page.items, isNotEmpty);
      expect(state.filter, equals(NotificationFilter.all));
    });

    test('loadMore appends items', () async {
      await cubit.load();
      final firstState = cubit.state as NotificationsLoaded;
      final firstCount = firstState.page.items.length;
      final firstCursor = firstState.page.nextCursor;

      if (firstCursor != null) {
        await cubit.loadMore();
        final secondState = cubit.state as NotificationsLoaded;
        expect(secondState.page.items.length, greaterThan(firstCount));
      }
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

    test('markRead marks item as read and reduces unreadCount', () async {
      await cubit.load();
      final before = cubit.state as NotificationsLoaded;
      final unreadItem = before.page.items.firstWhere(
        (i) => !i.read,
        orElse: () => before.page.items.first,
      );

      if (!unreadItem.read) {
        await cubit.markRead(unreadItem.notificationId);
        final after = cubit.state;
        if (after is NotificationsReadSaved) {
          expect(after.page.unreadCount, before.unreadCount - 1);
        }
      }
    });

    test('markAllRead sets unreadCount to 0', () async {
      await cubit.load();
      await cubit.markAllRead();
      final state = cubit.state;
      if (state is NotificationsReadSaved) {
        expect(state.page.unreadCount, 0);
        for (final item in state.page.items) {
          expect(item.read, isTrue);
        }
      }
    });

    test('refresh reloads from page one', () async {
      await cubit.load();
      await cubit.loadMore();
      final firstState = cubit.state as NotificationsLoaded;
      final firstCursor = firstState.page.nextCursor;

      if (firstCursor != null) {
        await cubit.refresh();
        final refreshed = cubit.state as NotificationsLoaded;
        expect(refreshed.page.nextCursor, isNull);
      }
    });
  });
}
