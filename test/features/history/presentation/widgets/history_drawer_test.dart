import 'dart:async';

import 'package:aqdy/core/error/failures.dart';
import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/core/theme/app_risk_colors.dart';
import 'package:aqdy/core/theme/app_theme.dart';
import 'package:aqdy/features/history/domain/entities/history_item.dart';
import 'package:aqdy/features/history/domain/entities/history_page.dart';
import 'package:aqdy/features/history/presentation/cubit/history_cubit.dart';
import 'package:aqdy/features/history/presentation/widgets/history_drawer.dart';
import 'package:aqdy/shared/widgets/app_filter_chip.dart';
import 'package:aqdy/shared/widgets/app_text_field.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/localized_app.dart';
import '../../../../helpers/memory_preferences_store.dart';
import '../../helpers/fakes.dart';

final _now = DateTime.utc(2026, 12, 19, 12);

Future<HistoryCubit> _pumpHistory(
  WidgetTester tester,
  FakeHistoryRepository repository, {
  ValueChanged<String>? onOpenChat,
  ValueChanged<String>? onChatDeleted,
  String language = 'en',
  double height = 700,
  ThemeData? theme,
}) async {
  final localeCubit = LocaleCubit(
    MemoryPreferencesStore(),
    fallback: Locale(language),
  );
  addTearDown(localeCubit.close);
  final cubit = HistoryCubit(
    repository,
    searchDebounce: const Duration(milliseconds: 10),
  );
  addTearDown(cubit.close);

  Widget section = BlocProvider.value(
    value: cubit,
    child: Scaffold(
      body: Align(
        alignment: AlignmentDirectional.topStart,
        child: SizedBox(
          width: 320,
          height: height,
          child: HistoryDrawerSection(
            onOpenChat: onOpenChat ?? (_) {},
            onChatDeleted: onChatDeleted,
            now: _now,
          ),
        ),
      ),
    ),
  );
  if (theme != null) {
    section = Theme(data: theme, child: section);
  }
  await tester.pumpWidget(
    localizedApp(localeCubit: localeCubit, home: section),
  );
  await tester.pump();
  return cubit;
}

Finder _inList(String text) =>
    find.descendant(of: find.byType(ListView), matching: find.text(text));

Finder _chip(String label) => find.widgetWithText(AppFilterChip, label);

Future<void> _tapChip(WidgetTester tester, String label) async {
  final chip = _chip(label);
  await tester.ensureVisible(chip);
  await tester.pump();
  await tester.tap(chip);
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('renders titles, relative time, risk lines and opens a chat', (
    tester,
  ) async {
    final repository = FakeHistoryRepository(
      page: HistoryPage(
        items: [
          testHistoryItem(
            'chat-1',
            title: 'Commercial Lease Agreement',
            risk: HistoryRisk.danger,
            type: HistoryContractType.rental,
            updatedAt: _now.subtract(const Duration(hours: 2)),
          ),
          testHistoryItem(
            'chat-2',
            title: 'Employment Contract',
            risk: HistoryRisk.caution,
            type: HistoryContractType.employment,
            updatedAt: _now.subtract(const Duration(minutes: 5)),
          ),
          testHistoryItem(
            'chat-3',
            title: 'Freelance Services Agreement',
            risk: HistoryRisk.safe,
            type: HistoryContractType.service,
            updatedAt: _now.subtract(const Duration(days: 3)),
          ),
          HistoryItem(
            chatId: 'chat-4',
            updatedAt: _now.subtract(const Duration(seconds: 10)),
          ),
        ],
      ),
    );
    String? opened;
    await _pumpHistory(tester, repository, onOpenChat: (id) => opened = id);

    expect(find.text('Commercial Lease Agreement'), findsOneWidget);
    expect(find.text('2 hours ago'), findsOneWidget);
    expect(find.text('5 mins ago'), findsOneWidget);
    expect(find.text('3 days ago'), findsOneWidget);
    expect(find.text('Just now'), findsOneWidget);

    expect(_inList('Danger'), findsOneWidget);
    expect(_inList('Caution'), findsOneWidget);
    expect(_inList('Safe'), findsOneWidget);
    expect(_inList('No result yet'), findsOneWidget);
    expect(_inList('Untitled analysis'), findsOneWidget);

    final dangerDot = tester.widget<Container>(
      find.byKey(const ValueKey('history-risk-dot-chat-1')),
    );
    final cautionDot = tester.widget<Container>(
      find.byKey(const ValueKey('history-risk-dot-chat-2')),
    );
    expect(
      (dangerDot.decoration! as BoxDecoration).color,
      AppRiskColors.light.danger.foreground,
    );
    expect(
      (cautionDot.decoration! as BoxDecoration).color,
      AppRiskColors.light.caution.foreground,
    );

    await tester.tap(find.text('Commercial Lease Agreement'));
    expect(opened, 'chat-1');
  });

  testWidgets('shows loading, empty history and no-match states', (
    tester,
  ) async {
    final pending = Completer<Result<HistoryPage>>();
    final repository = FakeHistoryRepository();
    repository.onFetch = (_) => pending.future;

    await _pumpHistory(tester, repository);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    pending.complete(const Result<HistoryPage>.success(HistoryPage(items: [])));
    await _settle(tester);

    expect(find.text('No analyses yet'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    repository.onFetch = null;
    repository.page = const HistoryPage(items: []);
    await _tapChip(tester, 'Safe');
    await _settle(tester);

    expect(find.text('No matching analyses'), findsOneWidget);
    expect(find.text('No analyses yet'), findsNothing);
    expect(repository.requests.last.risks, [HistoryRisk.safe]);
  });

  testWidgets('search is debounced and sent as q', (tester) async {
    final page = HistoryPage(
      items: [testHistoryItem('chat-1', title: 'Lease')],
    );
    final repository = FakeHistoryRepository(page: page);
    await _pumpHistory(tester, repository);

    expect(find.byType(AppTextField), findsOneWidget);
    expect(repository.requests, hasLength(1));

    await tester.enterText(find.byType(TextField), 'lease');
    await tester.pump(const Duration(milliseconds: 5));
    expect(repository.requests, hasLength(1));

    await tester.pump(const Duration(milliseconds: 20));
    await _settle(tester);

    expect(repository.requests, hasLength(2));
    expect(repository.requests.last.query, 'lease');
    expect(repository.requests.last.cursor, isNull);
    expect(find.text('Lease'), findsOneWidget);
  });

  testWidgets('risk chips multi-select and reload from page one', (
    tester,
  ) async {
    final repository = FakeHistoryRepository();
    await _pumpHistory(tester, repository);

    await _tapChip(tester, 'Safe');
    await _settle(tester);
    expect(repository.requests.last.risks, [HistoryRisk.safe]);
    expect(tester.widget<AppFilterChip>(_chip('Safe')).selected, isTrue);

    await _tapChip(tester, 'Danger');
    await _settle(tester);
    expect(repository.requests.last.risks, [
      HistoryRisk.safe,
      HistoryRisk.danger,
    ]);
    expect(tester.widget<AppFilterChip>(_chip('Danger')).selected, isTrue);

    await _tapChip(tester, 'Safe');
    await _settle(tester);
    expect(repository.requests.last.risks, [HistoryRisk.danger]);
    expect(tester.widget<AppFilterChip>(_chip('Safe')).selected, isFalse);
  });

  testWidgets('type sheet applies, clears and cancels contract types', (
    tester,
  ) async {
    final repository = FakeHistoryRepository();
    await _pumpHistory(tester, repository);

    await _tapChip(tester, 'Type');
    await tester.pumpAndSettle();
    expect(find.text('Contract type'), findsOneWidget);
    expect(find.text('Employment'), findsOneWidget);
    expect(find.text('Rental'), findsOneWidget);
    expect(find.byType(CheckboxListTile), findsWidgets);

    await tester.tap(find.text('Rental'));
    await tester.pump();
    await tester.tap(find.text('Service'));
    await tester.pump();
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    expect(repository.requests.last.types, [
      HistoryContractType.rental,
      HistoryContractType.service,
    ]);
    expect(tester.widget<AppFilterChip>(_chip('Type')).selected, isTrue);

    // Cancel leaves the selection untouched.
    final requestsBeforeCancel = repository.requests.length;
    await _tapChip(tester, 'Type');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sale'));
    await tester.pump();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(repository.requests, hasLength(requestsBeforeCancel));
    expect(repository.requests.last.types, [
      HistoryContractType.rental,
      HistoryContractType.service,
    ]);

    // Clear inside the sheet removes every selected type.
    await _tapChip(tester, 'Type');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear'));
    await tester.pump();
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(repository.requests.last.types, isEmpty);
    expect(tester.widget<AppFilterChip>(_chip('Type')).selected, isFalse);
  });

  testWidgets('date chip picks an inclusive range and toggles clear', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(500, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final repository = FakeHistoryRepository();
    await _pumpHistory(tester, repository);

    await _tapChip(tester, 'Date');
    await tester.pumpAndSettle();
    expect(find.byType(DateRangePickerDialog), findsOneWidget);

    await tester.tap(find.text('10').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('15').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(repository.requests.last.from, DateTime(2026, 12, 10));
    expect(repository.requests.last.to, DateTime(2026, 12, 15));
    expect(tester.widget<AppFilterChip>(_chip('Date')).selected, isTrue);

    await _tapChip(tester, 'Date');
    await _settle(tester);
    expect(repository.requests.last.from, isNull);
    expect(repository.requests.last.to, isNull);
    expect(tester.widget<AppFilterChip>(_chip('Date')).selected, isFalse);
  });

  testWidgets('load error shows retry and reloads page one', (tester) async {
    final item = testHistoryItem('chat-1', title: 'Recovered Lease');
    var calls = 0;
    final repository = FakeHistoryRepository();
    repository.onFetch = (_) async {
      calls++;
      if (calls == 1) {
        return const Result<HistoryPage>.failure(
          ServerFailure('internal', statusCode: 500),
        );
      }
      return Result<HistoryPage>.success(HistoryPage(items: [item]));
    };

    await _pumpHistory(tester, repository);
    await _settle(tester);

    expect(find.text("Couldn't load history. Try again."), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await _settle(tester);

    expect(find.text('Recovered Lease'), findsOneWidget);
    expect(repository.requests, hasLength(2));
  });

  testWidgets('footer loads the next page with the cursor', (tester) async {
    final firstItems = [
      for (var i = 1; i <= 8; i++) testHistoryItem('chat-$i', title: 'Chat $i'),
    ];
    final nextItem = testHistoryItem('chat-9', title: 'Chat 9');
    final nextPage = Completer<Result<HistoryPage>>();
    final repository = FakeHistoryRepository();
    repository.onFetch = (request) {
      if (request.cursor == null) {
        return Future.value(
          Result<HistoryPage>.success(
            HistoryPage(items: firstItems, nextCursor: 'cursor-1'),
          ),
        );
      }
      return nextPage.future;
    };

    final cubit = await _pumpHistory(tester, repository, height: 380);
    expect(find.text('Chat 1'), findsOneWidget);
    expect(repository.requests, hasLength(1));

    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pump();
    await tester.pump();
    await tester.pump();

    expect(repository.requests, hasLength(2));
    expect(repository.requests.last.cursor, 'cursor-1');
    expect(cubit.state.isLoadingMore, isTrue);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    nextPage.complete(
      Result<HistoryPage>.success(HistoryPage(items: [nextItem])),
    );
    await _settle(tester);

    expect(cubit.state.items, hasLength(9));
    expect(cubit.state.items.last.chatId, 'chat-9');
    expect(cubit.state.nextCursor, isNull);
    expect(cubit.state.isLoadingMore, isFalse);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('footer failure keeps items and retry loads the next page', (
    tester,
  ) async {
    final firstItems = [
      for (var i = 1; i <= 8; i++) testHistoryItem('chat-$i', title: 'Chat $i'),
    ];
    final nextItem = testHistoryItem('chat-9', title: 'Chat 9');
    var cursorCalls = 0;
    final repository = FakeHistoryRepository();
    repository.onFetch = (request) async {
      if (request.cursor == null) {
        return Result<HistoryPage>.success(
          HistoryPage(items: firstItems, nextCursor: 'cursor-1'),
        );
      }
      cursorCalls++;
      if (cursorCalls == 1) {
        return const Result<HistoryPage>.failure(NetworkFailure('offline'));
      }
      return Result<HistoryPage>.success(HistoryPage(items: [nextItem]));
    };

    final cubit = await _pumpHistory(tester, repository, height: 380);
    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pump();
    await tester.pump();
    await tester.pump();

    expect(cubit.state.items, hasLength(8));
    expect(find.text('Try again'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await _settle(tester);

    expect(cubit.state.items, hasLength(9));
    expect(cubit.state.loadMoreError, isNull);
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('long press confirm: cancel keeps item, delete removes it', (
    tester,
  ) async {
    final repository = FakeHistoryRepository(
      page: HistoryPage(
        items: [
          testHistoryItem('chat-1', title: 'Commercial Lease Agreement'),
          testHistoryItem('chat-2', title: 'Employment Contract'),
        ],
      ),
    );
    await _pumpHistory(tester, repository);

    await tester.longPress(find.text('Commercial Lease Agreement'));
    await tester.pumpAndSettle();
    expect(find.text('Delete analysis?'), findsOneWidget);
    expect(
      find.text(
        'This permanently deletes this chat, its analyses and reminders.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(repository.deleted, isEmpty);
    expect(find.text('Commercial Lease Agreement'), findsOneWidget);

    await tester.longPress(find.text('Commercial Lease Agreement'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(repository.deleted, ['chat-1']);
    expect(find.text('Commercial Lease Agreement'), findsNothing);
    expect(find.text('Employment Contract'), findsOneWidget);
  });

  testWidgets('swipe confirms before deleting', (tester) async {
    final repository = FakeHistoryRepository(
      page: HistoryPage(
        items: [testHistoryItem('chat-1', title: 'Swipe Me Lease')],
      ),
    );
    await _pumpHistory(tester, repository);

    await tester.drag(find.text('Swipe Me Lease'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(find.text('Delete analysis?'), findsOneWidget);

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(repository.deleted, ['chat-1']);
    expect(find.text('Swipe Me Lease'), findsNothing);
  });

  testWidgets('delete failure keeps the item and shows a SnackBar', (
    tester,
  ) async {
    final repository = FakeHistoryRepository(
      page: HistoryPage(
        items: [testHistoryItem('chat-1', title: 'Sticky Lease')],
      ),
    );
    repository.onDelete = (_) async =>
        const Result<void>.failure(NetworkFailure('offline'));
    final cubit = await _pumpHistory(tester, repository);

    await tester.longPress(find.text('Sticky Lease'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Sticky Lease'), findsOneWidget);
    expect(
      find.text("Couldn't delete the analysis. Try again."),
      findsOneWidget,
    );
    expect(cubit.state.deleteError, isNull);
  });

  testWidgets(
    'successful delete calls onChatDeleted, cancel and failure do not',
    (tester) async {
      final repository = FakeHistoryRepository(
        page: HistoryPage(
          items: [
            testHistoryItem('chat-1', title: 'Delete Me Lease'),
            testHistoryItem('chat-2', title: 'Keep Me Lease'),
          ],
        ),
      );
      final deleted = <String>[];
      await _pumpHistory(tester, repository, onChatDeleted: deleted.add);

      await tester.longPress(find.text('Delete Me Lease'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(deleted, isEmpty);

      repository.onDelete = (_) async =>
          const Result<void>.failure(NetworkFailure('offline'));
      await tester.longPress(find.text('Delete Me Lease'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(deleted, isEmpty);

      repository.onDelete = null;
      await tester.longPress(find.text('Delete Me Lease'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(deleted, ['chat-1']);
    },
  );

  testWidgets('swipe delete calls onChatDeleted after success', (tester) async {
    final repository = FakeHistoryRepository(
      page: HistoryPage(
        items: [testHistoryItem('chat-1', title: 'Swipe Me Lease')],
      ),
    );
    final deleted = <String>[];
    await _pumpHistory(tester, repository, onChatDeleted: deleted.add);

    await tester.drag(find.text('Swipe Me Lease'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(deleted, ['chat-1']);
  });

  testWidgets('renders Arabic RTL labels without overflow', (tester) async {
    final repository = FakeHistoryRepository(
      page: HistoryPage(
        items: [
          testHistoryItem(
            'chat-1',
            title: 'عقد إيجار تجاري',
            risk: HistoryRisk.danger,
            type: HistoryContractType.rental,
            updatedAt: _now.subtract(const Duration(hours: 1)),
          ),
          testHistoryItem(
            'chat-2',
            title: 'عقد عمل',
            risk: HistoryRisk.caution,
            type: HistoryContractType.employment,
          ),
          testHistoryItem(
            'chat-3',
            title: 'اتفاقية عدم إفصاح',
            risk: HistoryRisk.safe,
            type: HistoryContractType.nda,
          ),
          testHistoryItem('chat-4', title: 'بدون تحليل'),
        ],
      ),
    );
    await _pumpHistory(tester, repository, language: 'ar');

    final sectionContext = tester.element(find.byType(HistoryDrawerSection));
    expect(Directionality.of(sectionContext), TextDirection.rtl);
    expect(find.text('ابحث في التحليلات'), findsOneWidget);
    expect(find.text('النوع'), findsOneWidget);
    expect(find.text('التاريخ'), findsOneWidget);
    expect(_inList('خطر'), findsOneWidget);
    expect(_inList('حذر'), findsOneWidget);
    expect(_inList('آمن'), findsOneWidget);
    expect(_inList('لا توجد نتيجة بعد'), findsOneWidget);
    expect(find.text('عقد إيجار تجاري'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('uses dark risk colors on a dark theme', (tester) async {
    final repository = FakeHistoryRepository(
      page: HistoryPage(
        items: [
          testHistoryItem('chat-1', risk: HistoryRisk.danger),
          testHistoryItem('chat-2', risk: HistoryRisk.caution),
          testHistoryItem('chat-3', risk: HistoryRisk.safe),
        ],
      ),
    );
    await _pumpHistory(
      tester,
      repository,
      theme: AppTheme.dark(const Locale('en')),
    );

    final context = tester.element(find.byType(HistoryDrawerSection));
    expect(Theme.of(context).brightness, Brightness.dark);
    final dot = tester.widget<Container>(
      find.byKey(const ValueKey('history-risk-dot-chat-1')),
    );
    expect(
      (dot.decoration! as BoxDecoration).color,
      AppRiskColors.dark.danger.foreground,
    );
    expect(_inList('Danger'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
