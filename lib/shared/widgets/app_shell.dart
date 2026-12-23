import 'package:aqdy/shared/widgets/app_drawer.dart';
import 'package:aqdy/shared/widgets/app_header.dart';
import 'package:material_ui/material_ui.dart';

/// Holds the inner-header title and actions set by the active route.
///
/// The shell passes the controller down through [AppHeaderScope]; a route
/// updates it with its own owner object and clears it on dispose. [clear] only
/// clears the header when [owner] is still the active owner, so a route being
/// replaced cannot wipe the header set by its successor.
class AppHeaderController extends ChangeNotifier {
  Object? _owner;
  String? _title;
  List<Widget> _actions = const [];
  bool _disposed = false;

  /// Whether a route currently provides the header.
  bool get hasRouteHeader => _owner != null;

  /// Title set by the active route, if any.
  String? get title => _owner == null ? null : _title;

  /// Actions set by the active route, if any.
  List<Widget> get actions => _owner == null ? const [] : _actions;

  /// Sets the route-provided header content for [owner].
  void update(Object owner, {String? title, List<Widget> actions = const []}) {
    if (_disposed) return;
    _owner = owner;
    _title = title;
    _actions = List.unmodifiable(actions);
    notifyListeners();
  }

  /// Clears the route-provided header content when [owner] still owns it.
  void clear(Object owner) {
    if (_disposed || _owner != owner) return;
    _owner = null;
    _title = null;
    _actions = const [];
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Makes the shell's [AppHeaderController] available to route children.
class AppHeaderScope extends InheritedNotifier<AppHeaderController> {
  const AppHeaderScope({
    super.key,
    required AppHeaderController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppHeaderController of(BuildContext context) {
    final controller = maybeOf(context);
    assert(controller != null, 'No AppHeaderScope found above this context.');
    return controller!;
  }

  static AppHeaderController? maybeOf(BuildContext context) {
    return context.getInheritedWidgetOfExactType<AppHeaderScope>()?.notifier;
  }
}

/// Frame around every screen inside the router shell: [AppHeader] on top, the
/// screen in the middle, and [AppDrawer] on the side.
///
/// The shell knows no feature: the router passes [child] and the callbacks,
/// and the composition root passes the [history] and [profileFooter] slots.
/// A route can also set its own header title and actions through
/// [AppHeaderScope].
class AppShell extends StatefulWidget {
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
    this.showLanguageSwitch = false,
    this.onSetLocale,
  });

  /// The screen for the current route.
  final Widget child;

  /// Optional inner-screen header title set by the composition root; null
  /// shows the brand. A route-provided title overrides it.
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

  /// Shows the language switch in the header (auth header mode only).
  final bool showLanguageSwitch;

  /// Called when the user picks a different language, with the new locale code.
  final void Function(String code)? onSetLocale;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final _header = AppHeaderController();

  @override
  void dispose() {
    _header.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppHeaderScope(
      controller: _header,
      child: AnimatedBuilder(
        animation: _header,
        builder: (context, _) {
          final routeHeader = _header.hasRouteHeader;
          return Scaffold(
            appBar: AppHeader(
              showLanguageSwitch: widget.showLanguageSwitch,
              onSetLocale: widget.onSetLocale,
              title: routeHeader ? _header.title : widget.title,
              avatar: widget.avatar,
              actions: routeHeader ? _header.actions : widget.actions,
              showBackArrow: widget.showBackArrow,
              onBackTap: widget.onBackTap,
            ),
            drawer: AppDrawer(
              history: widget.history,
              profileFooter: widget.profileFooter,
              onNewChat: widget.onNewChat,
              onNotifications: widget.onNotifications,
              onRemindMe: widget.onRemindMe,
              onSettings: widget.onSettings,
            ),
            body: widget.child,
          );
        },
      ),
    );
  }
}
