abstract interface class OrganizerRepository {
  /// Whether the signed-in user administers at least one group.
  /// False means they still need first-time setup.
  Future<bool> hasGroup();
}
