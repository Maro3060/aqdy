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
    this.title,
    this.actions = const [],
    this.history,
    this.profileFooter,
    this.avatar,
    this.onNewChat,
    this.onNotifications,
    this.onRemindMe,
    this.onSettings,
    this.showBackArrow = false,
    this.onBackTap,
  });

  /// The screen for the current route.
  final Widget child;

  /// Optional inner-screen header title set by the route; null shows the brand.
  final String? title;

  /// Extra header buttons after the drawer opener.
  final List<Widget> actions;

  /// History feature content, shown in the drawer.
  final Widget? history;

  /// Account area at the bottom of the drawer.
  final Widget? profileFooter;

  /// Avatar shown at the end of the inner-screen header; tap opens settings.
  final Widget? avatar;

  final VoidCallback? onNewChat;
  final VoidCallback? onNotifications;
  final VoidCallback? onRemindMe;
  final VoidCallback? onSettings;

  /// Shows a back arrow in place of the drawer opener when true.
  final bool showBackArrow;

  /// Called when the back arrow is tapped; used when [showBackArrow] is true.
  final VoidCallback? onBackTap;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppHeader(
        showLanguageSwitch: false,
        title: title,
        avatar: avatar,
        actions: actions,
        showBackArrow: showBackArrow,
        onBackTap: onBackTap,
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
