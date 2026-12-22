import 'package:aqdy/core/di/injection.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/features/history/domain/entities/history_page.dart';
import 'package:aqdy/features/history/history_drawer.dart';
import 'package:aqdy/features/history/presentation/cubit/history_cubit.dart';
import 'package:aqdy/shared/widgets/app_shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/localized_app.dart';
import '../../helpers/memory_preferences_store.dart';
import 'helpers/fakes.dart';

void main() {
  testWidgets('resolves the cubit from DI inside the shell drawer', (
    tester,
  ) async {
    final repository = FakeHistoryRepository(
      page: HistoryPage(
        items: [testHistoryItem('chat-42', title: 'Saved Lease')],
      ),
    );
    await getIt.reset();
    addTearDown(getIt.reset);
    getIt.registerFactory<HistoryCubit>(
      () => HistoryCubit(
        repository,
        searchDebounce: const Duration(milliseconds: 10),
      ),
    );

    final localeCubit = LocaleCubit(
      MemoryPreferencesStore(),
      fallback: const Locale('en'),
    );
    addTearDown(localeCubit.close);
    String? opened;

    await tester.pumpWidget(
      localizedApp(
        localeCubit: localeCubit,
        home: AppShell(
          history: HistoryDrawer(onOpenChat: (id) => opened = id),
          child: const SizedBox.shrink(),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();

    expect(find.text('History'), findsOneWidget);
    expect(find.text('Saved Lease'), findsOneWidget);
    expect(repository.requests, hasLength(1));

    await tester.tap(find.text('Saved Lease'));
    await tester.pumpAndSettle();

    expect(opened, 'chat-42');
    expect(find.text('Saved Lease'), findsNothing);
  });

  testWidgets('passes onChatDeleted through the DI wrapper', (tester) async {
    final repository = FakeHistoryRepository(
      page: HistoryPage(
        items: [testHistoryItem('chat-42', title: 'Saved Lease')],
      ),
    );
    await getIt.reset();
    addTearDown(getIt.reset);
    getIt.registerFactory<HistoryCubit>(
      () => HistoryCubit(
        repository,
        searchDebounce: const Duration(milliseconds: 10),
      ),
    );

    final localeCubit = LocaleCubit(
      MemoryPreferencesStore(),
      fallback: const Locale('en'),
    );
    addTearDown(localeCubit.close);
    final deleted = <String>[];

    await tester.pumpWidget(
      localizedApp(
        localeCubit: localeCubit,
        home: AppShell(
          history: HistoryDrawer(
            onOpenChat: (_) {},
            onChatDeleted: deleted.add,
          ),
          child: const SizedBox.shrink(),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.longPress(find.text('Saved Lease'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(deleted, ['chat-42']);
  });
}
