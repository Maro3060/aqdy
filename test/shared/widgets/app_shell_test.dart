import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/shared/widgets/app_header.dart';
import 'package:aqdy/shared/widgets/app_shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/localized_app.dart';
import '../../helpers/memory_preferences_store.dart';

void main() {
  Widget shell({
    LocaleCubit? localeCubit,
    Widget? history,
    Widget? profileFooter,
    VoidCallback? onNewChat,
    VoidCallback? onNotifications,
    VoidCallback? onRemindMe,
    VoidCallback? onSettings,
    bool showBackArrow = false,
    VoidCallback? onBackTap,
    bool showLanguageSwitch = false,
    void Function(String code)? onSetLocale,
  }) {
    return localizedApp(
      localeCubit: localeCubit ?? LocaleCubit(MemoryPreferencesStore()),
      home: AppShell(
        history: history,
        profileFooter: profileFooter,
        onNewChat: onNewChat,
        onNotifications: onNotifications,
        onRemindMe: onRemindMe,
        onSettings: onSettings,
        showBackArrow: showBackArrow,
        onBackTap: onBackTap,
        showLanguageSwitch: showLanguageSwitch,
        onSetLocale: onSetLocale,
        child: const Text('chat body'),
      ),
    );
  }

  Future<void> openDrawer(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
  }

  testWidgets('shows a route title in the header when given', (tester) async {
    await tester.pumpWidget(
      localizedApp(
        localeCubit: LocaleCubit(MemoryPreferencesStore()),
        home: const AppShell(title: 'Settings', child: Text('body')),
      ),
    );

    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('a route child sets and clears the header title and actions', (
    tester,
  ) async {
    final owner = Object();
    var taps = 0;
    late BuildContext childContext;
    final child = Builder(
      builder: (context) {
        childContext = context;
        return const Text('route body');
      },
    );
    await tester.pumpWidget(
      localizedApp(
        localeCubit: LocaleCubit(MemoryPreferencesStore()),
        home: AppShell(child: child),
      ),
    );

    expect(find.textContaining('Aqdy', findRichText: true), findsOneWidget);
    expect(find.byTooltip('Export PDF'), findsNothing);

    AppHeaderScope.of(childContext).update(
      owner,
      title: 'Residential Lease',
      actions: [
        AppHeaderAction(
          icon: Icons.download_outlined,
          tooltip: 'Export PDF',
          onPressed: () => taps++,
        ),
      ],
    );
    await tester.pump();

    expect(find.text('Residential Lease', findRichText: true), findsOneWidget);
    await tester.tap(find.byTooltip('Export PDF'));
    expect(taps, 1);

    AppHeaderScope.of(childContext).clear(owner);
    await tester.pump();

    expect(find.text('Residential Lease', findRichText: true), findsNothing);
    expect(find.byTooltip('Export PDF'), findsNothing);
    expect(find.textContaining('Aqdy', findRichText: true), findsOneWidget);
  });

  testWidgets('a route header overrides the shell title and falls back', (
    tester,
  ) async {
    final owner = Object();
    late BuildContext childContext;
    await tester.pumpWidget(
      localizedApp(
        localeCubit: LocaleCubit(MemoryPreferencesStore()),
        home: AppShell(
          title: 'Settings',
          child: Builder(
            builder: (context) {
              childContext = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
    expect(find.text('Settings', findRichText: true), findsOneWidget);

    AppHeaderScope.of(childContext).update(owner, title: 'Contract');
    await tester.pump();
    expect(find.text('Contract', findRichText: true), findsOneWidget);
    expect(find.text('Settings', findRichText: true), findsNothing);

    AppHeaderScope.of(childContext).clear(owner);
    await tester.pump();
    expect(find.text('Settings', findRichText: true), findsOneWidget);
  });

  testWidgets('back arrow replaces the menu and runs its callback', (
    tester,
  ) async {
    var backTaps = 0;
    await tester.pumpWidget(
      shell(showBackArrow: true, onBackTap: () => backTaps++),
    );

    expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    expect(find.byIcon(Icons.menu), findsNothing);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    expect(backTaps, 1);
  });

  testWidgets('shows the header and body, and opens the drawer slot', (
    tester,
  ) async {
    await tester.pumpWidget(shell(history: const Text('history slot')));

    expect(find.byType(AppHeader), findsOneWidget);
    expect(find.text('chat body'), findsOneWidget);
    expect(find.text('history slot'), findsNothing);

    await openDrawer(tester);

    expect(find.text('history slot'), findsOneWidget);
  });

  testWidgets('drawer runs every navigation callback', (tester) async {
    var newChat = 0;
    var notifications = 0;
    var remindMe = 0;
    var settings = 0;

    await tester.pumpWidget(
      shell(
        onNewChat: () => newChat++,
        onNotifications: () => notifications++,
        onRemindMe: () => remindMe++,
        onSettings: () => settings++,
      ),
    );

    Future<void> tapItem(String label) async {
      await openDrawer(tester);
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    await tapItem('New chat');
    expect(newChat, 1);
    await tapItem('Notifications');
    expect(notifications, 1);
    await tapItem('Remind me');
    expect(remindMe, 1);
    await tapItem('Settings');
    expect(settings, 1);
  });

  testWidgets('shell language switch calls onSetLocale with new code', (
    tester,
  ) async {
    final codes = <String>[];
    await tester.pumpWidget(
      shell(showLanguageSwitch: true, onSetLocale: (code) => codes.add(code)),
    );

    await tester.tap(
      find.text('EN / \u0639\u0631\u0628\u064a', findRichText: true),
    );
    await tester.pumpAndSettle();

    expect(codes, ['ar']);
  });

  testWidgets('hides items without a callback and renders the profile footer', (
    tester,
  ) async {
    await tester.pumpWidget(shell(profileFooter: const Text('profile slot')));

    await openDrawer(tester);

    expect(find.text('New chat'), findsNothing);
    expect(find.text('Notifications'), findsNothing);
    expect(find.text('Remind me'), findsNothing);
    expect(find.text('Settings'), findsNothing);
    expect(find.text('profile slot'), findsOneWidget);
  });

  testWidgets('works with no slots and no callbacks', (tester) async {
    await tester.pumpWidget(shell());

    await openDrawer(tester);

    expect(tester.takeException(), isNull);
  });

  testWidgets('drawer follows Arabic and RTL', (tester) async {
    final localeCubit = LocaleCubit(MemoryPreferencesStore());
    await localeCubit.toggle();

    await tester.pumpWidget(
      shell(
        localeCubit: localeCubit,
        onNewChat: () {},
        onNotifications: () {},
        onRemindMe: () {},
        onSettings: () {},
      ),
    );
    await openDrawer(tester);

    expect(
      Directionality.of(tester.element(find.text('chat body'))),
      TextDirection.rtl,
    );
    expect(find.text('محادثة جديدة'), findsOneWidget);
    expect(find.text('الإشعارات'), findsOneWidget);
    expect(find.text('ذكّرني'), findsOneWidget);
    expect(find.text('الإعدادات'), findsOneWidget);
  });

  testWidgets('menu button and drawer are on the same side in EN and AR', (
    tester,
  ) async {
    final localeCubit = LocaleCubit(MemoryPreferencesStore());
    addTearDown(localeCubit.close);

    await tester.pumpWidget(shell(localeCubit: localeCubit));
    expect(tester.getCenter(find.byIcon(Icons.menu)).dx, lessThan(400));
    await openDrawer(tester);
    expect(tester.getRect(find.byType(Drawer)).left, 0);
    await tester.tapAt(const Offset(790, 590));
    await tester.pumpAndSettle();

    await localeCubit.toggle();
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.byIcon(Icons.menu)).dx, greaterThan(400));
    await openDrawer(tester);
    expect(tester.getRect(find.byType(Drawer)).right, 800);
  });
}
