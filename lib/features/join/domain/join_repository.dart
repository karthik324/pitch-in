import 'package:team_balancer/team_balancer.dart';

import 'join_page_data.dart';

/// The player join page's server calls. Players aren't signed in: everything
/// goes through the public database functions in
/// `supabase/migrations/20261201120100_player_join_rpcs.sql`.
abstract interface class JoinRepository {
  /// The game and who's in. [phone] (remembered on this device) adds the
  /// visitor's own entry. Null if the game doesn't exist.
  Future<JoinPageData?> fetch(String gameId, {String? phone});

  /// Fires when anyone joins, drops out or pays. Listeners re-fetch.
  Stream<void> changes(String gameId);

  /// "I'm in". Takes a slot if one is free, otherwise joins the backups.
  Future<void> join({
    required String gameId,
    required String name,
    required String phone,
    required Position position,
  });

  Future<void> dropOut({required String gameId, required String phone});

  /// "I've paid". The organizer confirms it in the app.
  Future<void> claimPayment({required String gameId, required String phone});
}

enum JoinFailureKind {
  network,

  /// Kicked off or already played.
  closed,
  notFound,

  /// Not on the list any more (e.g. dropped out on another device).
  notJoined,
  invalid,
  unknown,
}

class JoinFailure implements Exception {
  const JoinFailure(this.kind, [this.cause]);

  final JoinFailureKind kind;
  final Object? cause;

  @override
  String toString() => 'JoinFailure($kind, $cause)';
}
