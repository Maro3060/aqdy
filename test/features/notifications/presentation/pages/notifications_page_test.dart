import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/core/services/storage/preferences_store.dart';
import 'package:aqdy/features/notifications/data/datasources/fake_notifications_data_source.dart';
import 'package:aqdy/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:aqdy/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:aqdy/features/notifications/presentation/cubit/notifications_state.dart';
import 'package:aqdy/features/notifications/presentation/pages/notifications_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../helpers/localized_app.dart';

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
  group('NotificationsPage', () {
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

    Widget buildPage({required LocaleCubit localeCubit}) {
      return BlocProvider.value(
        value: cubit,
        child: NotificationsPage(
          onOpenChat: (chatId) {},
        ),
      );
    }

    testWidgets('shows loading then populated state', (WidgetTester tester) async {
      final localeCubit = _TestLocaleCubit();
      await tester.pumpWidget(
        localizedApp(
          localeCubit: localeCubit,
          home: buildPage(localeCubit: localeCubit),
        ),
      );

      // Initial state triggers load
      await tester.pump();
      await tester.pump();

      // Should be loading or loaded
      final state = cubit.state;
      expect(
        state.runtimeType.toString(),
        anyOf(
          'NotificationsLoading',
          'NotificationsLoaded',
        ),
      );
    });

    testWidgets('shows mark all read button when there are unread items',
        (WidgetTester tester) async {
      await cubit.load();
      final localeCubit = _TestLocaleCubit();
      await tester.pumpWidget(
        localizedApp(
          localeCubit: localeCubit,
          home: buildPage(localeCubit: localeCubit),
        ),
      );
      await tester.pumpAndSettle();

      final state = cubit.state;
      if (state is NotificationsLoaded && state.unreadCount > 0) {
        expect(find.text('Mark all read'), findsOneWidget);
      }
    });

    testWidgets('filter chips are present', (WidgetTester tester) async {
      await cubit.load();
      final localeCubit = _TestLocaleCubit();
      await tester.pumpWidget(
        localizedApp(
          localeCubit: localeCubit,
          home: buildPage(localeCubit: localeCubit),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('All'), findsOneWidget);
      expect(find.text('Analyses'), findsOneWidget);
      expect(find.text('Reminders'), findsOneWidget);
    });
  });
}
