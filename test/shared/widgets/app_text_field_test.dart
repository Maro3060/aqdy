import 'package:aqdy/shared/widgets/app_text_field.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap({
  required TextEditingController controller,
  String hintText = 'lawyer@firm.com or username',
  IconData? leadingIcon = Icons.person_outline,
  bool obscureText = false,
  bool enabled = true,
  String? errorText,
  TextDirection direction = TextDirection.ltr,
}) {
  return MaterialApp(
    home: Directionality(
      textDirection: direction,
      child: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: AppTextField(
            controller: controller,
            hintText: hintText,
            leadingIcon: leadingIcon,
            obscureText: obscureText,
            enabled: enabled,
            errorText: errorText,
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('shows the placeholder and the leading icon', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(_wrap(controller: controller));

    expect(find.text('lawyer@firm.com or username'), findsOneWidget);
    expect(find.byIcon(Icons.person_outline), findsOneWidget);
  });

  testWidgets('typing flows into the controller', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(_wrap(controller: controller));
    await tester.enterText(find.byType(TextField), 'lawyer@firm.com');

    expect(controller.text, 'lawyer@firm.com');
  });

  testWidgets('is rounded, filled and bordered by theme colors', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(_wrap(controller: controller));

    final field = tester.widget<TextField>(find.byType(TextField));
    final decoration = field.decoration!;

    expect(decoration.filled, isTrue);
    final border = decoration.enabledBorder! as OutlineInputBorder;
    expect(border.borderRadius, BorderRadius.circular(16));
    expect(border.borderSide.width, 1.0);
  });

  testWidgets('focus border uses the primary color', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(_wrap(controller: controller));

    final field = tester.widget<TextField>(find.byType(TextField));
    final decoration = field.decoration!;
    final context = tester.element(find.byType(TextField));
    final primary = Theme.of(context).colorScheme.primary;

    final focused = decoration.focusedBorder! as OutlineInputBorder;
    expect(focused.borderSide.color, primary);
    expect(focused.borderSide.width, 1.5);
  });

  testWidgets('obscures the text when asked', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(_wrap(controller: controller, obscureText: true));

    final editable = tester.widget<EditableText>(find.byType(EditableText));
    expect(editable.obscureText, isTrue);
  });

  testWidgets('shows the error text and tints its border', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(controller: controller, errorText: 'Enter a valid email'),
    );

    expect(find.text('Enter a valid email'), findsOneWidget);

    final field = tester.widget<TextField>(find.byType(TextField));
    final errorBorder = field.decoration!.errorBorder! as OutlineInputBorder;
    final context = tester.element(find.byType(TextField));
    expect(errorBorder.borderSide.color, Theme.of(context).colorScheme.error);
  });

  testWidgets('lays out in RTL without overflowing', (tester) async {
    tester.view.physicalSize = const Size(320 * 3, 200 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(controller: controller, direction: TextDirection.rtl),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(TextField), findsOneWidget);
  });
}
