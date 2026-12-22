import 'package:aqdy/core/di/injection.dart';
import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/core/l10n/l10n.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/core/router/app_routes.dart';
import 'package:aqdy/features/notifications/domain/entities/notification_item.dart';
import 'package:aqdy/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:aqdy/features/notifications/notifications_routes.dart';
import 'package:aqdy/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:aqdy/features/notifications/presentation/pages/notifications_page.dart';
import 'package:aqdy/features/notifications/presentation/widgets/notification_item.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/memory_preferences_store.dart';

NotificationItem _item(String id, String title) {
  return NotificationItem(
    notificationId: id,
    type: 'analysis_done',
    chatId: 'chat-$id',
    title: title,
    read: false,
    createdAt: DateTime.utc(2026, 12, 21, 12),
  );
}

NotificationPage _page(String id, String title) {
  return NotificationPage(
    items: [_item(id, title)],
    unreadCount: 1,
    nextCursor: null,
  );
}

class _ScriptedRepository implements NotificationsRepository {
  _ScriptedRepository(this.pages);

  final List<NotificationPage> pages;
  int listCalls = 0;

  @override
  Future<Result<NotificationPage>> list({
    required int limit,
    required String? cursor,
    required NotificationFilter filter,
  }) async {
    final page = pages[listCalls.clamp(0, pages.length - 1)];
    listCalls++;
    return Result.success(page);
  }

  @override
  Future<Result<bool>> markRead(String notificationId) async =>
      const Result.success(true);

  @override
  Future<Result<int>> markAllRead() async => const Result.success(0);
}

Future<void> _pumpRouter(
  WidgetTester tester,
  GoRouter router,
  LocaleCubit localeCubit,
) async {
  await tester.pumpWidget(
    BlocProvider.value(
      value: localeCubit,
      child: BlocBuilder<LocaleCubit, Locale>(
        builder: (context, locale) => MaterialApp.router(
          routerConfig: router,
          locale: locale,
          supportedLocales: LocaleCubit.supportedLocales,
          localizationsDelegates: [
            ...featureL10nDelegates,
            ...GlobalMaterialLocalizations.delegates,
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('declares the notifications route', () {
    final routes = notificationsRoutes(onOpenChat: (_) {});
    expect(routes.whereType<GoRoute>().map((route) => route.path), [
      AppRoutes.notifications,
    ]);
  });

  testWidgets('leaving and returning creates a fresh cubit and reloads', (
    tester,
  ) async {
    await getIt.reset();
    addTearDown(getIt.reset);

    final repository = _ScriptedRepository([
      _page('n-1', 'First visit'),
      _page('n-2', 'Second visit'),
    ]);
    var created = 0;
    getIt.registerFactory<NotificationsCubit>(() {
      created++;
      return NotificationsCubit(repository);
    });

    final router = GoRouter(
      initialLocation: AppRoutes.notifications,
      routes: [
        ...notificationsRoutes(onOpenChat: (_) {}),
        GoRoute(path: '/away', builder: (context, state) => const Text('Away')),
      ],
    );
    addTearDown(router.dispose);
    final localeCubit = LocaleCubit(MemoryPreferencesStore());
    addTearDown(localeCubit.close);

    await _pumpRouter(tester, router, localeCubit);

    expect(created, 1);
    expect(repository.listCalls, 1);
    expect(find.text('Your review of "First visit" is ready.'), findsOneWidget);

    router.go('/away');
    await tester.pumpAndSettle();
    expect(find.text('Away'), findsOneWidget);

    router.go(AppRoutes.notifications);
    await tester.pumpAndSettle();

    expect(created, 2);
    expect(repository.listCalls, 2);
    expect(
      find.text('Your review of "Second visit" is ready.'),
      findsOneWidget,
    );
    expect(find.text('Your review of "First visit" is ready.'), findsNothing);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('invokes onOpenChat with the notification chatId on tap', (
    tester,
  ) async {
    await getIt.reset();
    addTearDown(getIt.reset);

    final repository = _ScriptedRepository([_page('n-1', 'Lease')]);
    getIt.registerFactory<NotificationsCubit>(
      () => NotificationsCubit(repository),
    );
    String? openedChatId;

    final router = GoRouter(
      initialLocation: AppRoutes.notifications,
      routes: notificationsRoutes(
        onOpenChat: (chatId) => openedChatId = chatId,
      ),
    );
    addTearDown(router.dispose);
    final localeCubit = LocaleCubit(MemoryPreferencesStore());
    addTearDown(localeCubit.close);

    await _pumpRouter(tester, router, localeCubit);

    expect(find.byType(NotificationsPage), findsOneWidget);
    await tester.tap(find.byType(NotificationItemCard).first);
    await tester.pumpAndSettle();

    expect(openedChatId, 'chat-n-1');

    await tester.pumpWidget(const SizedBox());
  });
}
