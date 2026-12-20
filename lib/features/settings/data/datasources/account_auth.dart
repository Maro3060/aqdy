/// Firebase account actions used by settings (sign out, delete account).
abstract interface class AccountAuth {
  Future<void> signOut();

  /// Whether the current Firebase sign-in happened within [within].
  /// Used to confirm recent login before wiping server data.
  Future<bool> isSignedInRecently({Duration within = const Duration(minutes: 5)});

  /// Deletes the signed-in Firebase account.
  Future<void> deleteAccount();
}
