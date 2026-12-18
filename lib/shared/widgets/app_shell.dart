import 'package:aqdy/core/l10n/generated/shared_l10n_extension.dart';
import 'package:aqdy/shared/widgets/app_drawer.dart';
import 'package:aqdy/shared/widgets/app_header.dart';
import 'package:material_ui/material_ui.dart';

/// Frame around every screen inside the router shell: [AppHeader] on top, the
/// screen in the middle, and [AppDrawer] on the side.
///
/// The shell knows no feature: the router passes [child] and the callbacks,
/// and the composition root passes the [history] and [profileFooter] slots.
class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.child,
    this.actions = const [],
    this.history,
    this.profileFooter,
    this.onNewChat,
    this.onNotifications,
    this.onRemindMe,
    this.onSettings,
  });

  /// The screen for the current route.
  final Widget child;

  /// Extra header buttons after the drawer opener and the language switch.
  final List<Widget> actions;

  /// History feature content, shown in the drawer.
  final Widget? history;

  /// Account area at the bottom of the drawer.
  final Widget? profileFooter;

  final VoidCallback? onNewChat;
  final VoidCallback? onNotifications;
  final VoidCallback? onRemindMe;
  final VoidCallback? onSettings;

  @override
  Widget build(BuildContext context) {
    final l10n = context.sharedL10n;

    return Scaffold(
      appBar: AppHeader(
        actions: [
          Builder(
            builder: (context) => AppHeaderAction(
              icon: Icons.menu,
              tooltip: l10n.openMenuTooltip,
              onPressed: () => Scaffold.of(context).openDrawer(),
            ),
          ),
          ...actions,
        ],
      ),
      drawer: AppDrawer(
        history: history,
        profileFooter: profileFooter,
        onNewChat: onNewChat,
        onNotifications: onNotifications,
        onRemindMe: onRemindMe,
        onSettings: onSettings,
      ),
      body: child,
    );
  }
}
