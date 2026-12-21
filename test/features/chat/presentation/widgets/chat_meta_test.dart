import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/features/chat/presentation/widgets/chat_meta.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/localized_app.dart';
import '../../../../helpers/memory_preferences_store.dart';

LocaleCubit _localeCubit(WidgetTester tester) {
  final localeCubit = LocaleCubit(MemoryPreferencesStore());
  addTearDown(localeCubit.close);
  return localeCubit;
}

void main() {
  testWidgets('messageClockTime formats a UTC timestamp in local time', (
    tester,
  ) async {
    final utc = DateTime.utc(2026, 12, 17, 22, 30);
    String? actual;
    String? expected;
    await tester.pumpWidget(
      localizedApp(
        localeCubit: _localeCubit(tester),
        home: Builder(
          builder: (context) {
            actual = messageClockTime(context, utc);
            expected = MaterialLocalizations.of(context).formatTimeOfDay(
              TimeOfDay.fromDateTime(utc.toLocal()),
              alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(
                context,
              ),
            );
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(actual, expected);
  });

  testWidgets('relativeChatTime formats an old UTC date in local time', (
    tester,
  ) async {
    final utc = DateTime.utc(2026, 12, 1, 23, 30);
    final now = DateTime(2026, 12, 20, 12);
    String? formatted;
    await tester.pumpWidget(
      localizedApp(
        localeCubit: _localeCubit(tester),
        home: Builder(
          builder: (context) {
            formatted = relativeChatTime(
              context,
              time: utc,
              now: now,
              justNow: 'Just now',
              minutesAgo: (minutes) => '$minutes mins ago',
              hoursAgo: (hours) => '$hours hrs ago',
              daysAgo: (days) => '$days days ago',
              localeName: 'en',
            );
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(formatted, DateFormat.yMMMd('en').format(utc.toLocal()));
  });
}
