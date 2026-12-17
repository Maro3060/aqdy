import 'package:aqdy/shared/widgets/app_chat_input_bar.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/shared/widgets/shared_widgets_preview.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/memory_preferences_store.dart';

void main() {
  testWidgets('no overflow when the keyboard opens on a phone', (tester) async {
    // A typical phone: 393x851 logical px, keyboard ~336 px tall.
    tester.view.devicePixelRatio = 2.75;
    tester.view.physicalSize = const Size(393 * 2.75, 851 * 2.75);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      SharedWidgetsPreview(localeCubit: LocaleCubit(MemoryPreferencesStore())),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(TextField).last);
    tester.view.viewInsets = const FakeViewPadding(bottom: 336 * 2.75);
    await tester.pumpAndSettle();

    expect(find.byType(AppChatInputBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
