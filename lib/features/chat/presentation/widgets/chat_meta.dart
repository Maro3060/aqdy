import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Relative time for an answer: "Just now", "5 mins ago", then a date after a
/// week, using the shared time strings.
String relativeChatTime(
  BuildContext context, {
  required DateTime time,
  required String justNow,
  required String Function(int minutes) minutesAgo,
  required String Function(int hours) hoursAgo,
  required String Function(int days) daysAgo,
  required String localeName,
  DateTime? now,
}) {
  final localTime = time.toLocal();
  final elapsed = (now ?? DateTime.now()).difference(localTime);
  if (elapsed.inMinutes < 1) return justNow;
  if (elapsed.inHours < 1) return minutesAgo(elapsed.inMinutes);
  if (elapsed.inDays < 1) return hoursAgo(elapsed.inHours);
  if (elapsed.inDays < 7) return daysAgo(elapsed.inDays);
  return DateFormat.yMMMd(localeName).format(localTime);
}

/// "You · 10:42" style meta row above a message.
class MessageMeta extends StatelessWidget {
  const MessageMeta({super.key, required this.sender, required this.time});

  final String sender;
  final String time;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: sender,
            style: TextStyle(
              color: colors.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          TextSpan(
            text: ' · $time',
            style: TextStyle(color: colors.onSurfaceVariant),
          ),
        ],
      ),
      style: theme.textTheme.bodySmall,
    );
  }
}

/// Clock time for a user message, in the device's 12/24h preference.
String messageClockTime(BuildContext context, DateTime time) {
  return MaterialLocalizations.of(context).formatTimeOfDay(
    TimeOfDay.fromDateTime(time.toLocal()),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
}
