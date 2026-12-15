import 'package:aqdy/shared/widgets/app_header.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap({
  VoidCallback? onLanguageTap,
  VoidCallback? onHelpTap,
  TextDirection direction = TextDirection.ltr,
  double width = 390,
}) {
  return MaterialApp(
    home: Directionality(
      textDirection: direction,
      child: Align(
        alignment: Alignment.topCenter,
        child: SizedBox(
          width: width,
          child: Scaffold(
            body: AppHeader(
              title: 'Aqdy',
              badge: 'AI',
              languageCode: 'EN',
              languageLabel: 'عربي',
              onLanguageTap: onLanguageTap ?? () {},
              onHelpTap: onHelpTap ?? () {},
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('shows brand, badge and both language labels', (tester) async {
    await tester.pumpWidget(_wrap());

    expect(find.textContaining('Aqdy', findRichText: true), findsOneWidget);
    expect(find.textContaining('AI', findRichText: true), findsOneWidget);
    expect(find.textContaining('EN'), findsOneWidget);
    expect(find.textContaining('عربي'), findsOneWidget);
  });

  testWidgets('fires the language and help callbacks', (tester) async {
    var languageTaps = 0;
    var helpTaps = 0;

    await tester.pumpWidget(
      _wrap(onLanguageTap: () => languageTaps++, onHelpTap: () => helpTaps++),
    );

    await tester.tap(find.textContaining('EN'));
    await tester.tap(find.byIcon(Icons.help_outline));
    await tester.pump();

    expect(languageTaps, 1);
    expect(helpTaps, 1);
  });

  testWidgets('lays out in RTL without overflowing a narrow screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320 * 3, 200 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _wrap(direction: TextDirection.rtl, width: 320),
    );

    expect(tester.takeException(), isNull);
    expect(find.textContaining('Aqdy', findRichText: true), findsOneWidget);
  });
}
