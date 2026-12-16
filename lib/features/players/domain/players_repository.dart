import '../../games/domain/game.dart';
import 'group_player.dart';
import 'player_stats.dart';
import 'results_ratings.dart';

/// The organizer's players and their private ratings (Players.dc.html).
abstract interface class PlayersRepository {
  Future<List<GroupPlayer>> fetchPlayers(String groupId);

  /// Games with saved teams and a score, for results-based ratings.
  Future<List<RatedGame>> fetchRatedGames(String groupId);

  /// The group's games whose kickoff has passed (for streaks).
  Future<List<PastGame>> fetchPastGames(String groupId);

  /// Sets the private rating; null clears it.
  Future<void> setRating(String playerId, int? rating);

  /// Preferred position (the default on their next join).
  Future<void> setPosition(String playerId, Position position);

  /// Someone the organizer found who didn't use the join link.
  /// [phone] is normalized ("+91…") or null.
  Future<GroupPlayer> addPlayer({
    required String groupId,
    required String name,
    String? phone,
    Position? position,
    int? rating,
  });
}

enum PlayersFailureKind { network, duplicatePhone, unknown }

class PlayersFailure implements Exception {
  const PlayersFailure(this.kind, [this.cause]);

  final PlayersFailureKind kind;
  final Object? cause;

  @override
  String toString() => 'PlayersFailure($kind, $cause)';
}
