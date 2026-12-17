/// Organizer authentication (PLAN.md §8.1). Players never sign in.
abstract interface class AuthRepository {
  /// The signed-in user's id, or null when signed out. Emits the current
  /// value first, then every change.
  Stream<String?> get userIdChanges;

  /// The signed-in organizer's Google profile, or null when signed out.
  OrganizerAccount? get currentUser;

  /// Google account picker → Supabase session.
  /// Throws [AuthFailure] (including `cancelled` when the user backs out).
  Future<void> signInWithGoogle();

  Future<void> signOut();

  /// Deletes the organizer's account, and their group if they're its only
  /// organizer (`delete_my_account`), then signs out. Throws [AuthFailure]
  /// if the deletion didn't happen; nothing is deleted in that case.
  Future<void> deleteAccount();
}

class OrganizerAccount {
  const OrganizerAccount({required this.id, this.email, this.name});

  final String id;
  final String? email;

  /// Full name from Google, used to pre-fill first-time setup.
  final String? name;
}
