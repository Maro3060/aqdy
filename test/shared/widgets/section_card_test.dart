import 'package:aqdy/shared/widgets/section_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('renders title and child', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SectionCard(
          title: 'Appearance',
          child: Text('Child content'),
        ),
      ),
    );
    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('Child content'), findsOneWidget);
  });

  testWidgets('renders optional icon', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SectionCard(
          title: 'Appearance',
          icon: Icons.settings,
          child: Text('Child content'),
        ),
      ),
    );
    expect(find.byIcon(Icons.settings), findsOneWidget);
  });

  testWidgets('has section card shape', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SectionCard(
          title: 'Plan',
          child: Text('Plan content'),
        ),
      ),
    );
    expect(find.byType(SectionCard), findsOneWidget);
  });
}
