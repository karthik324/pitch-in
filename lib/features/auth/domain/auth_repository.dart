/// Organizer authentication (PLAN.md §8.1). Players never sign in.
abstract interface class AuthRepository {
  /// The signed-in user's id, or null when signed out. Emits the current
  /// value first, then every change.
  Stream<String?> get userIdChanges;

  /// Google account picker → Supabase session.
  /// Throws [AuthFailure] (including `cancelled` when the user backs out).
  Future<void> signInWithGoogle();

  Future<void> signOut();
}
