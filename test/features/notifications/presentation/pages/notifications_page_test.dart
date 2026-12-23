import 'dart:async';

import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/core/services/storage/preferences_store.dart';
import 'package:aqdy/features/notifications/data/datasources/fake_notifications_data_source.dart';
import 'package:aqdy/features/notifications/data/datasources/notifications_data_source.dart';
import 'package:aqdy/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:aqdy/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:aqdy/features/notifications/presentation/cubit/notifications_state.dart';
import 'package:aqdy/features/notifications/presentation/pages/notifications_page.dart';
import 'package:aqdy/features/notifications/presentation/widgets/notification_item.dart';
import 'package:aqdy/shared/widgets/app_filter_chip.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/localized_app.dart';

class _TestLocaleCubit extends LocaleCubit {
  _TestLocaleCubit({String language = 'en'})
    : super(_TestPreferencesStore(), fallback: Locale(language));

  @override
  Future<void> load() async {}
}

class _TestPreferencesStore implements PreferencesStore {
  final _values = <String, Object>{};
  @override
  Future<bool?> getBool(String key) async => _values[key] as bool?;
  @override
  Future<int?> getInt(String key) async => _values[key] as int?;
  @override
  Future<String?> getString(String key) async => _values[key] as String?;
  @override
  Future<void> setBool(String key, bool value) async => _values[key] = value;
  @override
  Future<void> setInt(String key, int value) async => _values[key] = value;
  @override
  Future<void> setString(String key, String value) async =>
      _values[key] = value;
  @override
  Future<void> remove(String key) async => _values.remove(key);
}

class _PendingMarkDataSource extends FakeNotificationsDataSource {
  _PendingMarkDataSource();

  final markReadCompleter = Completer<void>();
  final markAllCompleter = Completer<void>();

  @override
  Future<void> markRead(String notificationId) => markReadCompleter.future;

  @override
  Future<void> markAllRead() => markAllCompleter.future;
}

class _FailingListDataSource implements NotificationsDataSource {
  int listCalls = 0;

  @override
  Future<Map<String, dynamic>> list({
    required int limit,
    required String? cursor,
  }) async {
    listCalls++;
    throw const ServerException('raw server failure');
  }

  @override
  Future<void> markRead(String notificationId) async {}

  @override
  Future<void> markAllRead() async {}
}

Map<String, Object?> _notification(
  String id, {
  String type = 'analysis_done',
  String? title = 'Lease',
  bool read = false,
  DateTime? createdAt,
}) {
  return {
    'notification_id': id,
    'type': type,
    'chat_id': 'chat-$id',
    'title': title,
    'read': read,
    'created_at': (createdAt ?? DateTime.utc(2026, 12, 21, 10))
        .toIso8601String(),
  };
}

NotificationsCubit _cubitWithSource(NotificationsDataSource source) {
  return NotificationsCubit(
    NotificationsRepositoryImpl(source, const FailureMapper()),
  );
}

void main() {
  group('NotificationsPage', () {
    late NotificationsCubit cubit;

    setUp(() {
      cubit = _cubitWithSource(FakeNotificationsDataSource());
    });

    tearDown(() async {
      await cubit.close();
    });

    Future<void> pumpPage(
      WidgetTester tester, {
      required NotificationsCubit cubit,
      LocaleCubit? localeCubit,
      DateTime? now,
      void Function(String chatId)? onOpenChat,
    }) async {
      await tester.pumpWidget(
        localizedApp(
          localeCubit: localeCubit ?? _TestLocaleCubit(),
          home: BlocProvider.value(
            value: cubit,
            child: NotificationsPage(
              onOpenChat: onOpenChat ?? (chatId) {},
              now: now,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows loading then populated state without an AppBar', (
      WidgetTester tester,
    ) async {
      await pumpPage(tester, cubit: cubit);

      expect(cubit.state, isA<NotificationsLoaded>());
      expect(find.byType(NotificationItemCard), findsWidgets);
      expect(find.byType(AppBar), findsNothing);
    });

    testWidgets('marking read keeps the list on screen and saves the read', (
      WidgetTester tester,
    ) async {
      final source = _PendingMarkDataSource();
      final pendingCubit = _cubitWithSource(source);
      addTearDown(pendingCubit.close);
      await pumpPage(tester, cubit: pendingCubit);

      await tester.tap(find.byType(NotificationItemCard).first);
      await tester.pump();

      expect(pendingCubit.state, isA<NotificationsMarkingRead>());
      expect(tester.takeException(), isNull);
      expect(find.byType(NotificationItemCard), findsWidgets);

      source.markReadCompleter.complete();
      await tester.pumpAndSettle();

      expect(pendingCubit.state, isA<NotificationsReadSaved>());
      expect(tester.takeException(), isNull);
    });

    testWidgets('marking all read keeps the list on screen', (
      WidgetTester tester,
    ) async {
      final source = _PendingMarkDataSource();
      final pendingCubit = _cubitWithSource(source);
      addTearDown(pendingCubit.close);
      await pumpPage(tester, cubit: pendingCubit);

      await tester.tap(find.text('Mark all read'));
      await tester.pump();

      expect(pendingCubit.state, isA<NotificationsMarkingAllRead>());
      expect(tester.takeException(), isNull);
      expect(find.byType(NotificationItemCard), findsWidgets);

      source.markAllCompleter.complete();
      await tester.pumpAndSettle();

      expect(pendingCubit.state, isA<NotificationsReadSaved>());
      expect(tester.takeException(), isNull);
    });

    testWidgets('mark read keeps the selected filter chip', (
      WidgetTester tester,
    ) async {
      await pumpPage(tester, cubit: cubit);

      await tester.tap(find.text('Analyses'));
      await tester.pumpAndSettle();
      expect((cubit.state as NotificationsLoaded).filter.name, 'analyses');

      await tester.tap(find.byType(NotificationItemCard).first);
      await tester.pumpAndSettle();

      expect(cubit.state, isA<NotificationsReadSaved>());
      final chips = tester.widgetList<AppFilterChip>(
        find.byType(AppFilterChip),
      );
      expect(
        chips.firstWhere((chip) => chip.label == 'Analyses').selected,
        isTrue,
      );
      expect(chips.firstWhere((chip) => chip.label == 'All').selected, isFalse);
    });

    testWidgets('empty filtered result keeps the filter chips visible', (
      WidgetTester tester,
    ) async {
      final source = FakeNotificationsDataSource(
        items: FakeNotifications([
          _notification('r-1', type: 'reminder_due', title: 'Pay rent'),
        ]),
      );
      final remindersCubit = _cubitWithSource(source);
      addTearDown(remindersCubit.close);
      await pumpPage(tester, cubit: remindersCubit);

      await tester.tap(find.text('Analyses'));
      await tester.pumpAndSettle();

      final state = remindersCubit.state as NotificationsLoaded;
      expect(state.filter.name, 'analyses');
      expect(state.page.items, isEmpty);
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Analyses'), findsOneWidget);
      expect(find.text('Reminders'), findsOneWidget);
      expect(find.text('No notifications'), findsOneWidget);
    });

    testWidgets('pagination loads the next page when the footer appears', (
      WidgetTester tester,
    ) async {
      final now = DateTime.now();
      final items = [
        for (var i = 0; i < 25; i++)
          _notification(
            'n-$i',
            title: 'Contract $i',
            createdAt: now.subtract(Duration(minutes: i + 1)),
          ),
      ];
      final pagedCubit = _cubitWithSource(
        FakeNotificationsDataSource(items: FakeNotifications(items)),
      );
      addTearDown(pagedCubit.close);
      await pumpPage(tester, cubit: pagedCubit, now: now);

      expect(pagedCubit.items.length, 20);
      for (var i = 0; i < 4 && pagedCubit.items.length < 25; i++) {
        await tester.drag(find.byType(ListView), const Offset(0, -2500));
        await tester.pumpAndSettle();
      }

      expect(pagedCubit.items.length, 25);
    });

    testWidgets('groups items into Today and Earlier', (
      WidgetTester tester,
    ) async {
      final now = DateTime.now();
      final groupedCubit = _cubitWithSource(
        FakeNotificationsDataSource(
          items: FakeNotifications([
            _notification(
              'n-today',
              title: 'Today Lease',
              createdAt: now.toUtc(),
            ),
            _notification(
              'n-earlier',
              title: 'Earlier Lease',
              createdAt: now.toUtc().subtract(const Duration(days: 2)),
            ),
          ]),
        ),
      );
      addTearDown(groupedCubit.close);
      await pumpPage(tester, cubit: groupedCubit, now: now);

      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Earlier'), findsOneWidget);
    });

    testWidgets('all page strings are localized in Arabic', (
      WidgetTester tester,
    ) async {
      final now = DateTime.now();
      final arabicCubit = _cubitWithSource(
        FakeNotificationsDataSource(
          items: FakeNotifications([
            _notification(
              'n-today',
              title: 'عقد إيجار',
              createdAt: now.toUtc(),
            ),
            _notification(
              'n-earlier',
              title: 'عقد عمل',
              createdAt: now.toUtc().subtract(const Duration(days: 2)),
            ),
          ]),
        ),
      );
      addTearDown(arabicCubit.close);
      await pumpPage(
        tester,
        cubit: arabicCubit,
        localeCubit: _TestLocaleCubit(language: 'ar'),
        now: now,
      );

      expect(find.text('تحديد الكل كمقروء'), findsOneWidget);
      expect(find.text('الكل'), findsOneWidget);
      expect(find.text('التحليلات'), findsOneWidget);
      expect(find.text('التذكيرات'), findsOneWidget);
      expect(find.text('اليوم'), findsOneWidget);
      expect(find.text('سابقاً'), findsOneWidget);
      expect(find.text('Mark all read'), findsNothing);
      expect(find.text('All'), findsNothing);
      expect(find.text('Analyses'), findsNothing);
      expect(find.text('Reminders'), findsNothing);
      expect(find.text('Today'), findsNothing);
      expect(find.text('Earlier'), findsNothing);
    });

    testWidgets('error state shows localized text instead of raw failure', (
      WidgetTester tester,
    ) async {
      final source = _FailingListDataSource();
      final failingCubit = _cubitWithSource(source);
      addTearDown(failingCubit.close);
      await pumpPage(tester, cubit: failingCubit);

      expect(failingCubit.state, isA<NotificationsError>());
      expect(find.text('Something went wrong. Try again'), findsOneWidget);
      expect(find.text('raw server failure'), findsNothing);
      expect(find.text('Try again'), findsOneWidget);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(source.listCalls, 2);
    });
  });
}
