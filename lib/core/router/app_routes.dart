/// Every path the app navigates to, in one place.
///
/// Feature route lists build their `GoRoute`s on these constants, and the app
/// shell and drawer navigate with them, so a path changes in one place only.
abstract final class AppRoutes {
  /// Chat with no active session. Also where the app starts.
  static const chat = '/';

  /// Chat opened on one saved analysis; `:id` is the chat id.
  static const chatWithId = '/chat/:id';

  static const login = '/login';
  static const signup = '/signup';
  static const completeProfile = '/complete-profile';
  static const notifications = '/notifications';
  static const reminders = '/reminders';
  static const settings = '/settings';
  static const subscription = '/subscription';

  /// Path of the chat for [id], encoded so ids with spaces or `/` still work.
  static String chatFor(String id) => '/chat/${Uri.encodeComponent(id)}';
}
