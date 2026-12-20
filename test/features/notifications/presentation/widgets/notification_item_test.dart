import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/core/services/storage/preferences_store.dart';
import 'package:aqdy/features/notifications/domain/entities/notification_item.dart';
import 'package:aqdy/features/notifications/presentation/widgets/notification_item.dart';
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
  group('NotificationItemCard', () {
    testWidgets('renders analysis_done notification with unread dot', (
      WidgetTester tester,
    ) async {
      final item = NotificationItem(
        notificationId: 'n-1',
        type: 'analysis_done',
        chatId: 'chat-1',
        title: 'Lease Agreement',
        read: false,
        createdAt: DateTime(2026, 12, 19, 12, 0, 0),
      );

      final localeCubit = _TestLocaleCubit();
      await tester.pumpWidget(
        localizedApp(
          localeCubit: localeCubit,
          home: NotificationItemCard(
            item: item,
            onTap: () {},
          ),
        ),
      );

      expect(find.text('Analysis ready'), findsOneWidget);
      expect(
        find.text('Your review of "Lease Agreement" is ready.'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
    });

    testWidgets('renders analysis_failed notification with no title', (
      WidgetTester tester,
    ) async {
      final item = NotificationItem(
        notificationId: 'n-2',
        type: 'analysis_failed',
        chatId: 'chat-2',
        title: null,
        read: false,
        createdAt: DateTime(2026, 12, 19, 11, 0, 0),
      );

      final localeCubit = _TestLocaleCubit();
      await tester.pumpWidget(
        localizedApp(
          localeCubit: localeCubit,
          home: NotificationItemCard(
            item: item,
            onTap: () {},
          ),
        ),
      );

      // Title line and generic body line both read "Analysis failed".
      expect(find.text('Analysis failed'), findsNWidgets(2));
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
    });

    testWidgets('renders reminder_due notification', (WidgetTester tester) async {
      final item = NotificationItem(
        notificationId: 'n-3',
        type: 'reminder_due',
        chatId: 'chat-3',
        title: 'Ask about the deposit',
        read: true,
        createdAt: DateTime(2026, 12, 19, 10, 0, 0),
      );

      final localeCubit = _TestLocaleCubit();
      await tester.pumpWidget(
        localizedApp(
          localeCubit: localeCubit,
          home: NotificationItemCard(
            item: item,
            onTap: () {},
          ),
        ),
      );

      expect(find.text('Reminder'), findsOneWidget);
      expect(
        find.text('Your reminder "Ask about the deposit" is due.'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.access_alarm), findsOneWidget);
    });

    testWidgets('calls onTap when tapped', (WidgetTester tester) async {
      final item = NotificationItem(
        notificationId: 'n-1',
        type: 'analysis_done',
        chatId: 'chat-1',
        title: 'Lease',
        read: false,
        createdAt: DateTime(2026, 12, 19, 12, 0, 0),
      );

      var tapped = false;
      final localeCubit = _TestLocaleCubit();
      await tester.pumpWidget(
        localizedApp(
          localeCubit: localeCubit,
          home: NotificationItemCard(
            item: item,
            onTap: () => tapped = true,
          ),
        ),
      );

      await tester.tap(find.byType(NotificationItemCard));
      expect(tapped, isTrue);
    });
  });
}
