import 'package:aqdy/shared/widgets/app_bottom_nav.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _items = [
  AppBottomNavItem(
    label: 'Chat',
    icon: Icons.chat_bubble_outline,
    selectedIcon: Icons.chat_bubble,
  ),
  AppBottomNavItem(
    label: 'History',
    icon: Icons.history_outlined,
    selectedIcon: Icons.history,
  ),
];

Widget _wrap({required int currentIndex, ValueChanged<int>? onTap}) {
  return MaterialApp(
    home: Scaffold(
      bottomNavigationBar: AppBottomNav(
        items: _items,
        currentIndex: currentIndex,
        onTap: onTap ?? (_) {},
      ),
    ),
  );
}

void main() {
  testWidgets('renders every item label', (tester) async {
    await tester.pumpWidget(_wrap(currentIndex: 0));

    expect(find.text('Chat'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
  });

  testWidgets('shows the selected icon for the current index', (tester) async {
    await tester.pumpWidget(_wrap(currentIndex: 1));

    expect(find.byIcon(Icons.chat_bubble_outline), findsOneWidget);
    expect(find.byIcon(Icons.history), findsOneWidget);
    expect(find.byIcon(Icons.chat_bubble), findsNothing);
  });

  testWidgets('reports the tapped item index', (tester) async {
    final taps = <int>[];
    await tester.pumpWidget(_wrap(currentIndex: 0, onTap: taps.add));

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();

    expect(taps, [1]);
  });
}
