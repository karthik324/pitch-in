import '../../games/domain/game.dart';
import 'group_player.dart';
import 'player_stats.dart';
import 'results_ratings.dart';

/// A saved name/phone change. [isMe] when it's the organizer's own profile
/// (so the Group tab and the Games greeting update too).
typedef PlayerEdit = ({String id, String name, String? phone, bool isMe});

/// The organizer's players and their private ratings (Players.dc.html).
/// What [PlayersRepository.addPlayer] did: a new player, or a removed one
/// with the same phone brought back (with their history).
typedef AddedPlayer = ({GroupPlayer player, bool restored});

abstract interface class PlayersRepository {
  /// Everyone, including removed players ([GroupPlayer.removed]), whose
  /// ratings still count in results-based ratings.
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
  /// [phone] is normalized ("+91…") or null. If a removed player has that
  /// phone, they're brought back instead (name kept; [rating] applied).
  Future<AddedPlayer> addPlayer({
    required String groupId,
    required String name,
    String? phone,
    Position? position,
    int? rating,
  });

  /// Changes a player's name and phone ([phone] normalized or null). Fires
  /// [edited] once saved. Throws [PlayersFailure].
  Future<void> updatePlayer(
    String playerId, {
    required String name,
    String? phone,
  });

  /// Hides a player; their games, payments and ratings stay.
  Future<void> removePlayer(String playerId);

  /// Undoes [removePlayer].
  Future<void> restorePlayer(String playerId);

  /// Deletes for good. Only for players with no games (the database
  /// refuses anyone else, and the organizer's own profile).
  Future<void> deletePlayer(String playerId);

  /// Every successful [updatePlayer], from any tab.
  Stream<PlayerEdit> get edited;
}

enum PlayersFailureKind { network, duplicatePhone, unknown }

class PlayersFailure implements Exception {
  const PlayersFailure(this.kind, [this.cause]);

  final PlayersFailureKind kind;
  final Object? cause;

  @override
  String toString() => 'PlayersFailure($kind, $cause)';
}
