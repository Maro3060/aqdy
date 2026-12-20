import 'package:aqdy/features/settings/domain/settings_failure.dart';
import 'package:aqdy/features/settings/l10n/generated/settings_l10n.dart';

/// Localized text for settings error codes.
extension SettingsMessages on SettingsL10n {
  String errorText(SettingsErrorCode code) => switch (code) {
    SettingsErrorCode.network => errorNetwork,
    SettingsErrorCode.reauthRequired => errorReauthRequired,
    SettingsErrorCode.unknown => errorUnknown,
  };
}
