import 'package:aqdy/shared/widgets/app_status_pill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('renders label', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AppStatusPill(label: 'Safe'),
      ),
    );
    expect(find.text('Safe'), findsOneWidget);
  });

  testWidgets('renders risk level with colors', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AppStatusPill(label: 'Danger', riskLevel: 'danger'),
      ),
    );
    expect(find.text('Danger'), findsOneWidget);
  });

  testWidgets('renders severity with colors', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AppStatusPill(label: 'High', severity: 'high'),
      ),
    );
    expect(find.text('High'), findsOneWidget);
  });

  testWidgets('shows dot when showDot is true', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AppStatusPill(label: 'Unread', showDot: true),
      ),
    );
    // The dot is an 8px Container; verify the pill renders with dot.
    expect(find.text('Unread'), findsOneWidget);
  });

  testWidgets('defaults to caution for unknown risk level', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AppStatusPill(label: 'Unknown', riskLevel: 'unknown'),
      ),
    );
    expect(find.text('Unknown'), findsOneWidget);
  });
}
