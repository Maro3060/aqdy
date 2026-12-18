import 'package:firebase_auth/firebase_auth.dart';

/// Supplies the current user's Firebase ID token for backend requests.
abstract interface class IdTokenProvider {
  Future<String?> getIdToken({bool forceRefresh = false});
}

final class FirebaseIdTokenProvider implements IdTokenProvider {
  FirebaseIdTokenProvider(this._auth);

  final FirebaseAuth _auth;

  @override
  Future<String?> getIdToken({bool forceRefresh = false}) async {
    return await _auth.currentUser?.getIdToken(forceRefresh);
  }
}
