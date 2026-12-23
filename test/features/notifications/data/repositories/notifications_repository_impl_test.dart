import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/features/notifications/data/datasources/fake_notifications_data_source.dart';
import 'package:aqdy/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:aqdy/features/notifications/domain/entities/notification_item.dart';
import 'package:aqdy/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('NotificationsRepositoryImpl', () {
    late NotificationsRepository repository;

    setUp(() {
      repository = NotificationsRepositoryImpl(
        FakeNotificationsDataSource(),
        const FailureMapper(),
      );
    });

    test('list returns mapped page with latest analysis title', () async {
      final result = await repository.list(
        limit: 20,
        cursor: null,
        filter: NotificationFilter.all,
      );

      result.when(
        success: (page) {
          expect(page.items, isNotEmpty);
          expect(page.unreadCount, greaterThan(0));
          // First item should have a title (analysis_done)
          final first = page.items.first;
          expect(first.title, isNotNull);
        },
        failure: (failure) => fail('Unexpected failure: ${failure.message}'),
      );
    });

    test('list filters analyses only', () async {
      final result = await repository.list(
        limit: 20,
        cursor: null,
        filter: NotificationFilter.analyses,
      );

      result.when(
        success: (page) {
          for (final item in page.items) {
            expect(
              item.type,
              anyOf('analysis_done', 'analysis_failed'),
            );
          }
        },
        failure: (failure) => fail('Unexpected failure: ${failure.message}'),
      );
    });

    test('list filters reminders only', () async {
      final result = await repository.list(
        limit: 20,
        cursor: null,
        filter: NotificationFilter.reminders,
      );

      result.when(
        success: (page) {
          for (final item in page.items) {
            expect(item.type, 'reminder_due');
          }
        },
        failure: (failure) => fail('Unexpected failure: ${failure.message}'),
      );
    });

    test('markRead returns success', () async {
      final result = await repository.markRead('n-1');
      result.when(
        success: (value) => expect(value, isTrue),
        failure: (failure) => fail('Unexpected failure: ${failure.message}'),
      );
    });

    test('markAllRead returns success', () async {
      final result = await repository.markAllRead();
      result.when(
        success: (value) => expect(value, greaterThanOrEqualTo(0)),
        failure: (failure) => fail('Unexpected failure: ${failure.message}'),
      );
    });
  });
}
