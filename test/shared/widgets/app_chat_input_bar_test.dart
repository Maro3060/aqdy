import 'package:aqdy/core/l10n/l10n.dart';
import 'package:aqdy/core/theme/app_theme.dart';
import 'package:aqdy/shared/widgets/app_chat_input_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap({
  required TextEditingController controller,
  VoidCallback? onSend,
  VoidCallback? onAttach,
  VoidCallback? onMic,
  bool enabled = true,
  TextDirection direction = TextDirection.ltr,
  String? sendTooltip,
  String? attachTooltip,
  String? micTooltip,
  Locale locale = const Locale('en'),
  ThemeData? theme,
}) {
  return MaterialApp(
    theme: theme,
    locale: locale,
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: [
      ...featureL10nDelegates,
      ...GlobalMaterialLocalizations.delegates,
    ],
    home: Directionality(
      textDirection: direction,
      child: Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: AppChatInputBar(
            controller: controller,
            hintText: 'Ask Aqdy about the terms',
            onSend: onSend ?? () {},
            onAttach: onAttach ?? () {},
            onMic: onMic,
            enabled: enabled,
            sendTooltip: sendTooltip,
            attachTooltip: attachTooltip,
            micTooltip: micTooltip,
          ),
        ),
      ),
    ),
  );
}

Finder _tooltip(String message) =>
    find.byWidgetPredicate((w) => w is Tooltip && w.message == message);

void main() {
  testWidgets('shows the hint, send, mic and attach actions', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(_wrap(controller: controller, onMic: () {}));

    expect(find.text('Ask Aqdy about the terms'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_upward), findsOneWidget);
    expect(find.byIcon(Icons.mic_none), findsOneWidget);
    expect(find.byIcon(Icons.attach_file), findsOneWidget);
  });

  testWidgets('keeps the input borderless', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(_wrap(controller: controller));

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.decoration?.border, InputBorder.none);
    expect(field.decoration?.enabledBorder, InputBorder.none);
    expect(field.decoration?.focusedBorder, InputBorder.none);
  });

  testWidgets('inner field stays unfilled under the app themes', (
    tester,
  ) async {
    for (final theme in [
      AppTheme.light(const Locale('en')),
      AppTheme.dark(const Locale('en')),
    ]) {
      final controller = TextEditingController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(_wrap(controller: controller, theme: theme));

      final decorator = tester.widget<InputDecorator>(
        find.descendant(
          of: find.byType(TextField),
          matching: find.byType(InputDecorator),
        ),
      );
      expect(
        decorator.decoration.filled,
        isFalse,
        reason: 'the composer pill must not paint an inner filled box',
      );
    }
  });

  testWidgets('typing updates the controller and send reports the tap', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    var sends = 0;
    var attaches = 0;

    await tester.pumpWidget(
      _wrap(
        controller: controller,
        onSend: () => sends++,
        onAttach: () => attaches++,
      ),
    );

    await tester.enterText(find.byType(TextField), 'Check clause 4');
    expect(controller.text, 'Check clause 4');
    await tester.pump();

    await tester.tap(find.byIcon(Icons.arrow_upward));
    await tester.tap(find.byIcon(Icons.attach_file));
    await tester.pump();

    expect(sends, 1);
    expect(attaches, 1);
  });

  testWidgets('send is disabled while the field is empty', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    var sends = 0;

    await tester.pumpWidget(
      _wrap(controller: controller, onSend: () => sends++),
    );

    await tester.tap(find.byIcon(Icons.arrow_upward));
    await tester.pump();
    expect(sends, 0, reason: 'nothing to send with an empty field');

    await tester.enterText(find.byType(TextField), 'a');
    await tester.pump();
    await tester.tap(find.byIcon(Icons.arrow_upward));
    await tester.pump();
    expect(sends, 1, reason: 'a single character enables send');

    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    await tester.tap(find.byIcon(Icons.arrow_upward));
    await tester.pump();
    expect(sends, 1, reason: 'clearing the field disables send again');
  });

  testWidgets('whitespace alone does not enable send', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    var sends = 0;

    await tester.pumpWidget(
      _wrap(controller: controller, onSend: () => sends++),
    );

    for (final blank in [' ', '   ', '\n']) {
      await tester.enterText(find.byType(TextField), blank);
      await tester.pump();
      await tester.tap(find.byIcon(Icons.arrow_upward));
      await tester.pump();
    }

    expect(sends, 0);
  });

  testWidgets('an explicit canSend: false wins over non-empty text', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'Check clause 4');
    addTearDown(controller.dispose);
    var sends = 0;

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: featureL10nDelegates,
        home: Scaffold(
          body: AppChatInputBar(
            controller: controller,
            hintText: 'Ask Aqdy about the terms',
            onSend: () => sends++,
            onAttach: () {},
            canSend: false,
          ),
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.arrow_upward));
    await tester.pump();

    expect(sends, 0);
  });

  testWidgets('lays out in RTL without overflowing a narrow screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320 * 3, 200 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(controller: controller, onMic: () {}, direction: TextDirection.rtl),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('stays above the on-screen keyboard when hosted in the body', (
    tester,
  ) async {
    // 360 x 800 logical screen with a 300dp tall keyboard.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    tester.view.viewInsets = const FakeViewPadding(bottom: 900);
    addTearDown(tester.view.reset);

    final controller = TextEditingController();
    addTearDown(controller.dispose);

    // The supported placement: last child of the body, content above it.
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: featureL10nDelegates,
        home: Scaffold(
          body: Column(
            children: [
              const Expanded(child: SizedBox.expand()),
              AppChatInputBar(
                controller: controller,
                hintText: 'Ask Aqdy about the terms',
                onSend: () {},
                onAttach: () {},
              ),
            ],
          ),
          bottomNavigationBar: const SizedBox(height: 80),
        ),
      ),
    );

    const keyboardTop = 800.0 - 300.0;
    final bar = find.byType(AppChatInputBar);

    expect(
      tester.getBottomLeft(bar).dy,
      lessThanOrEqualTo(keyboardTop),
      reason: 'the composer must sit above the keyboard, not under it',
    );
    expect(
      tester.getTopLeft(bar).dy,
      greaterThanOrEqualTo(0),
      reason: 'the composer must stay on screen',
    );
  });

  testWidgets('send button has a default label when no tooltip is given', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(_wrap(controller: controller));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Send message'), findsOneWidget);
    expect(_tooltip('Send message'), findsOneWidget);
  });

  testWidgets('send button default label is translated', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(controller: controller, locale: const Locale('ar')),
    );
    await tester.pumpAndSettle();

    expect(_tooltip('إرسال الرسالة'), findsOneWidget);
  });

  testWidgets('send button uses the given tooltip', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(_wrap(controller: controller, sendTooltip: 'Ask'));
    await tester.pumpAndSettle();

    expect(_tooltip('Ask'), findsOneWidget);
    expect(_tooltip('Send message'), findsNothing);
  });

  testWidgets('attach and mic have default labels when no tooltip is given', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(_wrap(controller: controller, onMic: () {}));
    await tester.pumpAndSettle();

    expect(_tooltip('Attach file'), findsOneWidget);
    expect(_tooltip('Voice input'), findsOneWidget);
  });

  testWidgets('attach and mic default labels are translated', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(controller: controller, onMic: () {}, locale: const Locale('ar')),
    );
    await tester.pumpAndSettle();

    expect(_tooltip('إرفاق ملف'), findsOneWidget);
    expect(_tooltip('إدخال صوتي'), findsOneWidget);
  });

  testWidgets('attach and mic use the given tooltips', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(
        controller: controller,
        onMic: () {},
        attachTooltip: 'Add',
        micTooltip: 'Speak',
      ),
    );
    await tester.pumpAndSettle();

    expect(_tooltip('Add'), findsOneWidget);
    expect(_tooltip('Speak'), findsOneWidget);
    expect(_tooltip('Attach file'), findsNothing);
  });
}
