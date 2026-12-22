import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/features/chat/presentation/widgets/chat_markdown.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/localized_app.dart';
import '../../../../helpers/memory_preferences_store.dart';

Future<void> _pumpMarkdown(WidgetTester tester, String markdown) async {
  final localeCubit = LocaleCubit(MemoryPreferencesStore());
  addTearDown(localeCubit.close);
  await tester.pumpWidget(
    localizedApp(
      localeCubit: localeCubit,
      home: Scaffold(
        body: SingleChildScrollView(child: ChatMarkdown(markdown)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

String _plainText(WidgetTester tester) {
  return tester
      .widgetList<Text>(find.byType(Text))
      .map((text) => text.textSpan?.toPlainText() ?? text.data ?? '')
      .join('\n');
}

void main() {
  testWidgets('renders star bullets, italics and horizontal rules', (
    tester,
  ) async {
    await _pumpMarkdown(
      tester,
      '## Notes\n\n'
      '* first item\n'
      '* second item with *italic* text\n\n'
      '---\n\n'
      'After the rule.',
    );

    expect(find.byType(MarkdownBody), findsOneWidget);
    expect(find.textContaining('first item'), findsOneWidget);
    expect(find.textContaining('second item with'), findsOneWidget);
    expect(find.textContaining('After the rule.'), findsOneWidget);

    final plain = _plainText(tester);
    expect(plain, isNot(contains('* first item')));
    expect(plain, isNot(contains('*italic*')));
    expect(plain, isNot(contains('---')));
  });

  testWidgets('renders Markdown tables instead of raw pipes', (tester) async {
    await _pumpMarkdown(
      tester,
      '| Term | Risk |\n'
      '| --- | --- |\n'
      '| Deposit | high |\n',
    );

    expect(find.byType(Table), findsOneWidget);
    expect(find.textContaining('Term'), findsOneWidget);
    expect(find.textContaining('Deposit'), findsOneWidget);
    expect(_plainText(tester), isNot(contains('| Term |')));
  });
}
