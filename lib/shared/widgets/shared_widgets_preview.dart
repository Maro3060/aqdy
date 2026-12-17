// TEMPORARY demo entrypoint for manually checking the shared widgets on a
// device (AppHeader + AppBottomNav together).
// Run with:
//   flutter run -t lib/shared/widgets/shared_widgets_preview.dart
// Not part of the app. Delete after verification.
import 'package:aqdy/shared/widgets/app_bottom_nav.dart';
import 'package:aqdy/shared/widgets/app_chat_input_bar.dart';
import 'package:aqdy/shared/widgets/app_header.dart';
import 'package:aqdy/shared/widgets/app_notification_card.dart';
import 'package:aqdy/shared/widgets/app_primary_button.dart';
import 'package:aqdy/shared/widgets/app_text_field.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const _PreviewApp());

class _PreviewApp extends StatelessWidget {
  const _PreviewApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Shared widgets preview',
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
  bool _isArabic = false;
  final _composerController = TextEditingController();
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _composerController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Directionality(
      textDirection: _isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              AppHeader(
                title: 'Aqdy',
                badge: 'AI',
                languageCode: _isArabic ? 'عربي' : 'EN',
                languageLabel: _isArabic ? 'EN' : 'عربي',
                helpTooltip: 'Help',
                onLanguageTap: () => setState(() => _isArabic = !_isArabic),
                onHelpTap: () {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(const SnackBar(content: Text('Help tapped')));
                },
              ),
              Expanded(
                child: Center(
                  // Scrolls so the content still fits when the keyboard
                  // shrinks the body.
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _tabs[_index].selectedIcon,
                          size: 72,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _tabs[_index].label,
                          style: theme.textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Selected index: $_index',
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 32),
                        Padding(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: 24,
                          ),
                          child: Column(
                            children: [
                              AppTextField(
                                controller: _emailController,
                                hintText: _isArabic
                                    ? 'محامٍ@شركة.com أو اسم المستخدم'
                                    : 'lawyer@firm.com or username',
                                leadingIcon: Icons.person_outline,
                                keyboardType: TextInputType.emailAddress,
                              ),
                              const SizedBox(height: 16),
                              AppPrimaryButton(
                                label: _isArabic ? 'تسجيل الدخول' : 'Log in',
                                onPressed: () {},
                              ),
                              const SizedBox(height: 24),
                              AppNotificationCard(
                                title: _isArabic
                                    ? 'ملف PDF جاهز'
                                    : 'PDF Export Ready',
                                timestamp: _isArabic
                                    ? 'قبل ١٢ دقيقة'
                                    : '12 mins ago',
                                message: _isArabic
                                    ? 'تم إنشاء ملف PDF للقراءة فقط مع أختام '
                                          'توقيع رقمية موثّقة.'
                                    : 'Your read-only PDF has been generated '
                                          'with verified digital sign-seals.',
                                actionLabel: _isArabic
                                    ? 'تحميل PDF'
                                    : 'Download PDF',
                                onActionTap: () {},
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // The composer lives inside the body on purpose: a widget placed
              // in Scaffold.bottomNavigationBar is pinned to the bottom of the
              // screen and gets covered by the on-screen keyboard, while the
              // body is resized above it.
              if (_index == 0)
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8),
                  child: AppChatInputBar(
                    controller: _composerController,
                    hintText: _isArabic
                        ? 'اسأل عقدي عن البنود والشروط'
                        : 'Ask Aqdy about the terms',
                    onSend: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(_composerController.text)),
                      );
                      _composerController.clear();
                    },
                    onAttach: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Attach tapped')),
                      );
                    },
                    onMic: () {},
                  ),
                ),
            ],
          ),
        ),
        bottomNavigationBar: AppBottomNav(
          items: _tabs,
          currentIndex: _index,
          onTap: (index) => setState(() => _index = index),
        ),
      ),
    );
  }
}
