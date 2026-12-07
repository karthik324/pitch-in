abstract interface class OrganizerRepository {
  /// Whether the signed-in user administers at least one group.
  /// False means they still need first-time setup.
  Future<bool> hasGroup();

  /// First-time setup (PLAN.md §8.1): creates the group with the caller as
  /// owner, plus their own player profile, in one transaction.
  /// [phone] must already be normalized (see `PhoneNumber.parse`).
  /// Returns the new group's id. Throws [SetupFailure].
  Future<String> createGroup({
    required String groupName,
    required String name,
    required String phone,
  });
}

enum SetupFailureKind { network, invalid, unknown }

class SetupFailure implements Exception {
  const SetupFailure(this.kind, [this.debugMessage]);

  final SetupFailureKind kind;

  /// For logs only.
  final String? debugMessage;

  String get message => switch (kind) {
    SetupFailureKind.network =>
      "Couldn't reach the server. Check your connection and try again.",
    SetupFailureKind.invalid =>
      'Some details look wrong. Check them and try again.',
    SetupFailureKind.unknown => 'Something went wrong. Please try again.',
  };

  @override
  String toString() => 'SetupFailure($kind, $debugMessage)';
}
