// TEMPORARY demo entrypoint for manually checking AppBottomNav on a device.
// Run with:
//   flutter run -t lib/shared/widgets/app_bottom_nav_preview.dart
// Not part of the app. Delete after verification.
import 'package:aqdy/shared/widgets/app_bottom_nav.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const _PreviewApp());

class _PreviewApp extends StatelessWidget {
  const _PreviewApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AppBottomNav preview',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.dark,
        ),
      ),
      home: const _PreviewHome(),
    );
  }
}

const _tabs = <AppBottomNavItem>[
  AppBottomNavItem(
    label: 'Chat',
    icon: Icons.chat_bubble_outline,
    selectedIcon: Icons.chat_bubble,
  ),
  AppBottomNavItem(
    label: 'History',
    icon: Icons.history_outlined,
    selectedIcon: Icons.history,
  ),
  AppBottomNavItem(
    label: 'Reminders',
    icon: Icons.alarm_outlined,
    selectedIcon: Icons.alarm,
  ),
  AppBottomNavItem(
    label: 'Settings',
    icon: Icons.settings_outlined,
    selectedIcon: Icons.settings,
  ),
];

class _PreviewHome extends StatefulWidget {
  const _PreviewHome();

  @override
  State<_PreviewHome> createState() => _PreviewHomeState();
}

class _PreviewHomeState extends State<_PreviewHome> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(_tabs[_index].label)),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _tabs[_index].selectedIcon,
              size: 72,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(_tabs[_index].label, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(
              'Selected index: $_index',
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
      bottomNavigationBar: AppBottomNav(
        items: _tabs,
        currentIndex: _index,
        onTap: (index) => setState(() => _index = index),
      ),
    );
  }
}
