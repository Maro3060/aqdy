import 'package:aqdy/features/subscription/domain/subscription_failure.dart';
import 'package:aqdy/features/subscription/l10n/generated/subscription_l10n.dart';

/// Localized text for subscription error codes.
extension SubscriptionMessages on SubscriptionL10n {
  String errorText(SubscriptionErrorCode code) => switch (code) {
    SubscriptionErrorCode.network => errorNetwork,
    SubscriptionErrorCode.reauthRequired => errorUnknown,
    SubscriptionErrorCode.unknown => errorUnknown,
  };
}
