import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/features/settings/data/datasources/account_auth.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// [AccountAuth] on Firebase Auth.
class FirebaseAccountAuth implements AccountAuth {
  const FirebaseAccountAuth(this._auth);

  final FirebaseAuth _auth;

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> deleteAccount() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const ServerException('unauthorized', statusCode: 401);
    }
    await user.delete();
  }
}
