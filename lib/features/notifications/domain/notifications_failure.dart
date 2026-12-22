import 'package:aqdy/core/error/failures.dart';

/// Codes the notifications UI maps to localized messages.
enum NotificationsErrorKind { network, generic }

/// Maps any core failure to the code the notifications UI shows.
NotificationsErrorKind notificationsErrorOf(Failure failure) =>
    switch (failure) {
      NetworkFailure() => NotificationsErrorKind.network,
      _ => NotificationsErrorKind.generic,
    };
