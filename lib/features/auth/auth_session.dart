import 'dart:async';

import 'package:aqdy/core/router/app_routes.dart';
import 'package:aqdy/features/auth/domain/repositories/auth_repository.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Whether a user is signed in. Notifies when that changes, so the router can
/// run its redirect again (`refreshListenable`).
class AuthSession extends ChangeNotifier {
  AuthSession(AuthRepository auth) : _signedIn = auth.currentUser != null {
    _subscription = auth.authStateChanges().listen((user) {
      if ((user != null) == _signedIn) return;
      _signedIn = user != null;
      notifyListeners();
    });
  }

  late final StreamSubscription<Object?> _subscription;
  bool _signedIn;

  bool get isSignedIn => _signedIn;

  /// Called after sign-up or complete profile saved the profile, so listeners
  /// (app.dart reloads the drawer's profile) read the saved name.
  void profileSaved() => notifyListeners();

  /// The router redirect for this session (see [authRedirectFor]).
  String? redirect(BuildContext context, GoRouterState state) =>
      authRedirectFor(signedIn: _signedIn, path: state.matchedLocation);

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

/// Signed out: every page except login and sign-up goes to login.
///
/// A signed-in user is never moved here: after sign-in the login and sign-up
/// pages go to home or complete profile themselves, once the profile is read.
String? authRedirectFor({required bool signedIn, required String path}) {
  if (signedIn || path == AppRoutes.login || path == AppRoutes.signup) {
    return null;
  }
  return AppRoutes.login;
}
