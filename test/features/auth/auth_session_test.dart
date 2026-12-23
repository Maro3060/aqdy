import 'package:aqdy/core/router/app_routes.dart';
import 'package:aqdy/features/auth/auth_session.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fakes.dart';

void main() {
  late FakeAuthRepository auth;

  setUp(() => auth = FakeAuthRepository());

  group('AuthSession', () {
    test('starts from the current user', () {
      expect(AuthSession(auth).isSignedIn, isFalse);

      auth.currentUser = testUser;
      expect(AuthSession(auth).isSignedIn, isTrue);
    });

    test('notifies only when the signed-in state changes', () async {
      final session = AuthSession(auth);
      addTearDown(session.dispose);
      var notified = 0;
      session.addListener(() => notified++);

      auth.authStates.add(null);
      await pumpEventQueue();
      expect(notified, 0);

      auth.authStates.add(testUser);
      await pumpEventQueue();
      expect((session.isSignedIn, notified), (true, 1));

      auth.authStates.add(testUser);
      await pumpEventQueue();
      expect(notified, 1);

      auth.authStates.add(null);
      await pumpEventQueue();
      expect((session.isSignedIn, notified), (false, 2));
    });

    test('profileSaved notifies so the app reloads the profile', () {
      auth.currentUser = testUser;
      final session = AuthSession(auth);
      addTearDown(session.dispose);
      var notified = 0;
      session.addListener(() => notified++);

      session.profileSaved();

      expect((session.isSignedIn, notified), (true, 1));
    });
  });

  group('authRedirectFor', () {
    test('sends a signed-out user to login, except from login and sign-up', () {
      for (final path in [
        AppRoutes.chat,
        AppRoutes.settings,
        AppRoutes.completeProfile,
      ]) {
        expect(authRedirectFor(signedIn: false, path: path), AppRoutes.login);
      }
      expect(authRedirectFor(signedIn: false, path: AppRoutes.login), isNull);
      expect(authRedirectFor(signedIn: false, path: AppRoutes.signup), isNull);
    });

    test('never moves a signed-in user (the pages do after sign-in)', () {
      for (final path in [
        AppRoutes.chat,
        AppRoutes.login,
        AppRoutes.signup,
        AppRoutes.completeProfile,
      ]) {
        expect(authRedirectFor(signedIn: true, path: path), isNull);
      }
    });
  });
}
