/// Firebase account actions used by settings (sign out, delete account).
abstract interface class AccountAuth {
  Future<void> signOut();

  /// Deletes the signed-in Firebase account.
  Future<void> deleteAccount();
}
