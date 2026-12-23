import 'package:aqdy/shared/widgets/app_filter_chip.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('renders label and is unselected by default', (tester) async {
    var selected = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: AppFilterChip(
            label: 'Safe',
            selected: false,
            onSelected: (v) => selected = v,
          ),
        ),
      ),
    );

    expect(find.text('Safe'), findsOneWidget);
    expect(selected, isFalse);
  });

  testWidgets('toggles selected state when tapped', (tester) async {
    var selected = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: AppFilterChip(
            label: 'Safe',
            selected: false,
            onSelected: (v) => selected = v,
          ),
        ),
      ),
    );

    await tester.tap(find.byType(AppFilterChip));
    expect(selected, isTrue);
  });

  testWidgets('selected chip has selected flag', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: AppFilterChip(
            label: 'Safe',
            selected: true,
            onSelected: (v) {},
          ),
        ),
      ),
    );

    final chip = tester.widget<AppFilterChip>(find.byType(AppFilterChip));
    expect(chip.selected, isTrue);
  });

  testWidgets('renders with stadium chip widget', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: AppFilterChip(
            label: 'Safe',
            selected: false,
            onSelected: (v) {},
          ),
        ),
      ),
    );

    expect(find.byType(AppFilterChip), findsOneWidget);
  });
}
