import 'package:aqdy/core/theme/app_brand_colors.dart';
import 'package:aqdy/shared/widgets/app_primary_button.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap({
  required VoidCallback? onPressed,
  String label = 'Log in',
  IconData? icon = Icons.arrow_forward,
  TextDirection direction = TextDirection.ltr,
  AppBrandColors? brand,
}) {
  return MaterialApp(
    theme: ThemeData(extensions: [?brand]),
    home: Directionality(
      textDirection: direction,
      child: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: AppPrimaryButton(
            label: label,
            onPressed: onPressed,
            icon: icon,
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('renders the label and the trailing arrow', (tester) async {
    await tester.pumpWidget(_wrap(onPressed: () {}));

    expect(find.text('Log in'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_forward), findsOneWidget);
  });

  testWidgets('hides the icon when none is given', (tester) async {
    await tester.pumpWidget(_wrap(onPressed: () {}, icon: null));

    expect(find.text('Log in'), findsOneWidget);
    expect(find.byType(Icon), findsNothing);
  });

  testWidgets('reports taps', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_wrap(onPressed: () => taps++));

    await tester.tap(find.byType(AppPrimaryButton));
    await tester.pump();

    expect(taps, 1);
  });

  testWidgets('a null callback makes it inert and neutral', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_wrap(onPressed: null));

    await tester.tap(find.byType(AppPrimaryButton), warnIfMissed: false);
    await tester.pump();

    expect(taps, 0);
    final ink = tester.widget<Ink>(find.byType(Ink));
    final decoration = ink.decoration! as BoxDecoration;
    expect(decoration.gradient, isNull, reason: 'disabled has no gradient');
  });

  testWidgets('uses the brand gradient and a stadium shape', (tester) async {
    await tester.pumpWidget(_wrap(onPressed: () {}));

    final ink = tester.widget<Ink>(find.byType(Ink));
    final decoration = ink.decoration! as BoxDecoration;
    final gradient = decoration.gradient! as LinearGradient;

    expect(gradient.colors, [
      AppBrandColors.brand.gradientStart,
      AppBrandColors.brand.gradientEnd,
    ]);
    // Stops are resolved to plain alignments so the decoration cannot fall back
    // to LTR: LTR runs left -> right.
    expect(gradient.begin, Alignment.centerLeft);
    expect(gradient.end, Alignment.centerRight);
    expect(decoration.borderRadius, BorderRadius.circular(56 / 2));
  });

  testWidgets('reverses the gradient in RTL', (tester) async {
    await tester.pumpWidget(
      _wrap(onPressed: () {}, direction: TextDirection.rtl),
    );

    final ink = tester.widget<Ink>(find.byType(Ink));
    final gradient =
        (ink.decoration! as BoxDecoration).gradient! as LinearGradient;

    expect(gradient.begin, Alignment.centerRight);
    expect(gradient.end, Alignment.centerLeft);
  });

  testWidgets('leaves arrow mirroring to the framework in RTL', (tester) async {
    await tester.pumpWidget(
      _wrap(onPressed: () {}, direction: TextDirection.rtl),
    );

    final icon = tester.widget<Icon>(find.byType(Icon));
    expect(
      icon.icon!.matchTextDirection,
      isTrue,
      reason: 'Material arrows are mirrored by Icon when in RTL',
    );
    expect(
      find.ancestor(of: find.byType(Icon), matching: find.byType(Transform)),
      findsNothing,
      reason: 'a manual flip would cancel the framework mirror',
    );
  });

  testWidgets('keeps a long label on one line without overflowing', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        onPressed: () {},
        label: 'Continue with the standard subscription plan today',
      ),
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('takes its colors from the AppBrandColors theme extension', (
    tester,
  ) async {
    const brand = AppBrandColors(
      gradientStart: Color(0xFF111111),
      gradientEnd: Color(0xFF222222),
      onGradient: Color(0xFF333333),
    );
    await tester.pumpWidget(_wrap(onPressed: () {}, brand: brand));

    final ink = tester.widget<Ink>(find.byType(Ink));
    final gradient =
        (ink.decoration! as BoxDecoration).gradient! as LinearGradient;
    expect(gradient.colors, [brand.gradientStart, brand.gradientEnd]);
    expect(
      tester.widget<Text>(find.text('Log in')).style?.color,
      brand.onGradient,
    );
    expect(tester.widget<Icon>(find.byType(Icon)).color, brand.onGradient);
  });

  testWidgets('is announced as one button with its label once', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_wrap(onPressed: () {}));

    expect(
      tester.getSemantics(find.byType(AppPrimaryButton)),
      matchesSemantics(
        label: 'Log in',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasTapAction: true,
        hasFocusAction: true,
      ),
    );
    handle.dispose();
  });
}
