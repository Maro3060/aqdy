import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/core/services/storage/preferences_store.dart';
import 'package:aqdy/features/notifications/data/datasources/fake_notifications_data_source.dart';
import 'package:aqdy/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:aqdy/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:aqdy/features/notifications/presentation/cubit/notifications_state.dart';
import 'package:aqdy/features/notifications/presentation/pages/notifications_page.dart';
import 'package:aqdy/features/notifications/presentation/widgets/notification_item.dart';
import 'package:aqdy/features/notifications/notifications_routes.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import '../../helpers/localized_app.dart';

class _TestLocaleCubit extends LocaleCubit {
  _TestLocaleCubit() : super(_TestPreferencesStore());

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
  Future<void> setString(String key, String value) async => _values[key] = value;
  @override
  Future<void> remove(String key) async => _values.remove(key);
}

void main() {
  group('notificationsRoutes', () {
    testWidgets('accepts an onOpenChat callback', (WidgetTester tester) async {
      final routes = notificationsRoutes(
        onOpenChat: (chatId) {},
      );

      expect(routes, isNotEmpty);
      expect(routes.whereType<GoRoute>(), isNotEmpty);
    });

    testWidgets('invokes onOpenChat with the notification chatId on tap',
        (WidgetTester tester) async {
      final cubit = NotificationsCubit(
        NotificationsRepositoryImpl(
          FakeNotificationsDataSource(),
          const FailureMapper(),
        ),
      );
      await cubit.load();

      final state = cubit.state;
      final notification = switch (state) {
        NotificationsLoaded() => state.page.items.first,
        NotificationsReadSaved() => state.page.items.first,
        _ => throw Exception('Unexpected state: ${state.runtimeType}'),
      };
      String? openedChatId;

      await tester.pumpWidget(
        localizedApp(
          localeCubit: _TestLocaleCubit(),
          home: BlocProvider.value(
            value: cubit,
            child: NotificationsPage(
              onOpenChat: (chatId) => openedChatId = chatId,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap the first notification card (skip the filter chips header at index 0)
      await tester.tap(find.byType(NotificationItemCard).first);
      await tester.pumpAndSettle();

      expect(openedChatId, notification.chatId);

      cubit.dispose();
    });
  });
}
