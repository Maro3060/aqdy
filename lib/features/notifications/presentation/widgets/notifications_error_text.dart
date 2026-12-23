import 'package:aqdy/features/notifications/domain/notifications_failure.dart';
import 'package:aqdy/features/notifications/l10n/generated/notifications_l10n.dart';

/// User-facing text for a notifications request failure.
String notificationsErrorText(
  NotificationsL10n l10n,
  NotificationsErrorKind error,
) => switch (error) {
  NotificationsErrorKind.network => l10n.errorNetwork,
  NotificationsErrorKind.generic => l10n.errorGeneric,
};
