import 'package:aqdy/features/settings/domain/entities/settings_profile.dart';
import 'package:aqdy/features/settings/presentation/widgets/account_switcher_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// Shows the account switcher sheet.
Future<void> showAccountSwitcherSheet(
  BuildContext context, {
  required SettingsProfile profile,
  required VoidCallback onSignOut,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) =>
        AccountSwitcherSheet(profile: profile, onSignOut: onSignOut),
  );
}
