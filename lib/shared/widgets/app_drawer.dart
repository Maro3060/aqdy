import 'package:aqdy/core/l10n/generated/shared_l10n_extension.dart';
import 'package:material_ui/material_ui.dart';

/// Side drawer content: new chat, the history slot, navigation items and the
/// profile footer slot.
///
/// Shared widgets never import a feature or the router: the shell passes the
/// feature widgets (history, profile footer) and the navigation callbacks in.
class AppDrawer extends StatelessWidget {
  const AppDrawer({
    super.key,
    this.history,
    this.profileFooter,
    this.onNewChat,
    this.onNotifications,
    this.onRemindMe,
    this.onSettings,
  });

  /// History feature content: search, filter chips and the contract list.
  final Widget? history;

  /// Account area at the bottom, e.g. the profile and the settings shortcut.
  final Widget? profileFooter;

  /// Clears the current chat and starts a new one.
  final VoidCallback? onNewChat;

  final VoidCallback? onNotifications;
  final VoidCallback? onRemindMe;
  final VoidCallback? onSettings;

  /// Closes the drawer, then runs [onTap].
  ///
  /// [Navigator.maybePop] is asynchronous: it starts the close animation and
  /// returns immediately, so [onTap] is deferred to the next frame with
  /// [WidgetsBinding.instance.addPostFrameCallback]. Running the navigation
  /// synchronously in the same frame mutates the route stack mid-pop and can
  /// cause go_router to silently drop or misroute the navigation.
  void _select(BuildContext context, VoidCallback onTap) {
    Navigator.of(context).maybePop();
    WidgetsBinding.instance.addPostFrameCallback((_) => onTap());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.sharedL10n;

    Widget? navTile({
      required IconData icon,
      required String label,
      VoidCallback? onTap,
    }) {
      if (onTap == null) return null;
      return ListTile(
        leading: Icon(icon),
        title: Text(label),
        onTap: () => _select(context, onTap),
      );
    }

    final navTiles = [
      navTile(
        icon: Icons.notifications_outlined,
        label: l10n.notificationsLabel,
        onTap: onNotifications,
      ),
      navTile(
        icon: Icons.alarm_outlined,
        label: l10n.remindMeLabel,
        onTap: onRemindMe,
      ),
      navTile(
        icon: Icons.settings_outlined,
        label: l10n.settingsLabel,
        onTap: onSettings,
      ),
    ].whereType<Widget>().toList();

    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (onNewChat != null)
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 8),
                child: FilledButton.icon(
                  onPressed: () => _select(context, onNewChat!),
                  icon: const Icon(Icons.add_comment_outlined),
                  label: Text(l10n.newChatLabel),
                ),
              ),
            if (history != null) ...[
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 4),
                child: Text(
                  l10n.historyLabel,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              Expanded(child: history!),
            ] else
              const Spacer(),
            if (navTiles.isNotEmpty) const Divider(height: 1),
            ...navTiles,
            if (profileFooter != null)
              Padding(padding: const EdgeInsets.all(16), child: profileFooter!),
          ],
        ),
      ),
    );
  }
}
