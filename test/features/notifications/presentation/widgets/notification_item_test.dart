import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/core/services/storage/preferences_store.dart';
import 'package:aqdy/features/notifications/domain/entities/notification_item.dart';
import 'package:aqdy/features/notifications/presentation/widgets/notification_item.dart';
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

final _now = DateTime.utc(2026, 12, 19, 12);

NotificationItem _item({DateTime? createdAt}) {
  return NotificationItem(
    notificationId: 'n-1',
    type: 'analysis_done',
    chatId: 'chat-1',
    title: 'Lease Agreement',
    read: false,
    createdAt: createdAt ?? _now,
  );
}

void main() {
  group('NotificationItemCard', () {
    testWidgets('renders analysis_done notification with unread dot', (
      WidgetTester tester,
    ) async {
      final localeCubit = _TestLocaleCubit();
      await tester.pumpWidget(
        localizedApp(
          localeCubit: localeCubit,
          home: NotificationItemCard(item: _item(), now: _now, onTap: () {}),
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
          home: NotificationItemCard(item: item, now: _now, onTap: () {}),
        ),
      );

      expect(find.text('Analysis failed'), findsOneWidget);
      expect(find.text('Open the chat to try again.'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
    });

    testWidgets('analysis_done without a title uses the ready fallback', (
      WidgetTester tester,
    ) async {
      final item = NotificationItem(
        notificationId: 'n-4',
        type: 'analysis_done',
        chatId: 'chat-4',
        title: null,
        read: false,
        createdAt: _now,
      );

      final localeCubit = _TestLocaleCubit();
      await tester.pumpWidget(
        localizedApp(
          localeCubit: localeCubit,
          home: NotificationItemCard(item: item, now: _now, onTap: () {}),
        ),
      );

      expect(find.text('Analysis ready'), findsOneWidget);
      expect(find.text('Your review is ready.'), findsOneWidget);
      expect(find.text('Analysis failed'), findsNothing);
    });

    testWidgets('reminder_due without a title uses the due fallback', (
      WidgetTester tester,
    ) async {
      final item = NotificationItem(
        notificationId: 'n-5',
        type: 'reminder_due',
        chatId: 'chat-5',
        title: '',
        read: false,
        createdAt: _now,
      );

      final localeCubit = _TestLocaleCubit();
      await tester.pumpWidget(
        localizedApp(
          localeCubit: localeCubit,
          home: NotificationItemCard(item: item, now: _now, onTap: () {}),
        ),
      );

      expect(find.text('Reminder'), findsOneWidget);
      expect(find.text('Your reminder is due.'), findsOneWidget);
      expect(find.text('Analysis failed'), findsNothing);
    });

    testWidgets('fallbacks and failed body are localized in Arabic', (
      WidgetTester tester,
    ) async {
      Future<void> pumpItem(NotificationItem item) async {
        await tester.pumpWidget(
          localizedApp(
            localeCubit: _TestLocaleCubit(language: 'ar'),
            home: NotificationItemCard(item: item, now: _now, onTap: () {}),
          ),
        );
      }

      await pumpItem(
        NotificationItem(
          notificationId: 'n-6',
          type: 'analysis_done',
          chatId: 'chat-6',
          title: null,
          read: false,
          createdAt: _now,
        ),
      );
      expect(find.text('التحليل جاهز'), findsOneWidget);
      expect(find.text('مراجعتك جاهزة.'), findsOneWidget);

      await pumpItem(
        NotificationItem(
          notificationId: 'n-7',
          type: 'reminder_due',
          chatId: 'chat-7',
          title: null,
          read: false,
          createdAt: _now,
        ),
      );
      expect(find.text('تذكير'), findsOneWidget);
      expect(find.text('حان موعد تذكيرك.'), findsOneWidget);

      await pumpItem(
        NotificationItem(
          notificationId: 'n-8',
          type: 'analysis_failed',
          chatId: 'chat-8',
          title: null,
          read: false,
          createdAt: _now,
        ),
      );
      expect(find.text('فشل التحليل'), findsOneWidget);
      expect(find.text('افتح المحادثة وحاول مرة أخرى.'), findsOneWidget);
    });

    testWidgets('renders reminder_due notification', (
      WidgetTester tester,
    ) async {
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
          home: NotificationItemCard(item: item, now: _now, onTap: () {}),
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
      var tapped = false;
      final localeCubit = _TestLocaleCubit();
      await tester.pumpWidget(
        localizedApp(
          localeCubit: localeCubit,
          home: NotificationItemCard(
            item: _item(),
            now: _now,
            onTap: () => tapped = true,
          ),
        ),
      );

      await tester.tap(find.byType(NotificationItemCard));
      expect(tapped, isTrue);
    });

    testWidgets('relative time uses shared localized strings in English', (
      WidgetTester tester,
    ) async {
      Future<void> pumpAt(DateTime createdAt) async {
        await tester.pumpWidget(
          localizedApp(
            localeCubit: _TestLocaleCubit(),
            home: NotificationItemCard(
              item: _item(createdAt: createdAt),
              now: _now,
              onTap: () {},
            ),
          ),
        );
      }

      await pumpAt(_now.subtract(const Duration(seconds: 30)));
      expect(find.text('Just now'), findsOneWidget);

      await pumpAt(_now.subtract(const Duration(minutes: 5)));
      expect(find.text('5 mins ago'), findsOneWidget);

      await pumpAt(_now.subtract(const Duration(hours: 5)));
      expect(find.text('5 hours ago'), findsOneWidget);

      await pumpAt(_now.subtract(const Duration(days: 3)));
      expect(find.text('3 days ago'), findsOneWidget);

      await pumpAt(DateTime.utc(2026, 12, 1, 12));
      expect(find.text('Dec 1, 2026'), findsOneWidget);
    });

    testWidgets('relative time uses shared localized strings in Arabic', (
      WidgetTester tester,
    ) async {
      Future<void> pumpAt(DateTime createdAt) async {
        await tester.pumpWidget(
          localizedApp(
            localeCubit: _TestLocaleCubit(language: 'ar'),
            home: NotificationItemCard(
              item: _item(createdAt: createdAt),
              now: _now,
              onTap: () {},
            ),
          ),
        );
      }

      await pumpAt(_now.subtract(const Duration(seconds: 30)));
      expect(find.text('الآن'), findsOneWidget);

      await pumpAt(_now.subtract(const Duration(minutes: 5)));
      expect(find.text('قبل 5 دقائق'), findsOneWidget);

      await pumpAt(_now.subtract(const Duration(hours: 5)));
      expect(find.text('قبل 5 ساعات'), findsOneWidget);

      await pumpAt(_now.subtract(const Duration(days: 3)));
      expect(find.text('قبل 3 أيام'), findsOneWidget);
    });

    testWidgets('uses a directional start border', (WidgetTester tester) async {
      await tester.pumpWidget(
        localizedApp(
          localeCubit: _TestLocaleCubit(),
          home: NotificationItemCard(item: _item(), now: _now, onTap: () {}),
        ),
      );

      final border = tester
          .widgetList<Container>(
            find.descendant(
              of: find.byType(NotificationItemCard),
              matching: find.byType(Container),
            ),
          )
          .map((container) => (container.decoration as BoxDecoration?)?.border)
          .whereType<BorderDirectional>()
          .single;

      expect(border.start.width, 3);
      expect(border.top, BorderSide.none);
    });
  });
}
