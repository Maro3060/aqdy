import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/core/services/notifications/push_service.dart';
import 'package:aqdy/features/settings/data/datasources/account_auth.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// [AccountAuth] on Firebase Auth. Signing out goes through [PushService],
/// which unregisters this device from pushes before Firebase signs out.
class FirebaseAccountAuth implements AccountAuth {
  const FirebaseAccountAuth(this._auth, this._pushService);

  final FirebaseAuth _auth;
  final PushService _pushService;

  @override
  Future<void> signOut() => _pushService.signOut();

  @override
  Future<bool> isSignedInRecently({
    Duration within = const Duration(minutes: 5),
  }) async {
    final user = _auth.currentUser;
    if (user == null) return false;
    final lastSignIn = user.metadata.lastSignInTime;
    if (lastSignIn == null) return false;
    return DateTime.now().difference(lastSignIn) <= within;
  }

  @override
  Future<void> deleteAccount() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const ServerException('unauthorized', statusCode: 401);
    }
    await user.delete();
  }
}
