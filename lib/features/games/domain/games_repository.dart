import 'game.dart';
import 'new_game.dart';

abstract interface class GamesRepository {
  /// The group's games with their participations and results: all upcoming
  /// games plus the most recent past ones.
  Future<List<Game>> fetchGames(String groupId);

  /// Fires (with no data) whenever a game or participation in the group
  /// changes, e.g. a player joins from the web link. Listeners re-fetch.
  Stream<void> changes(String groupId);

  /// The group's defaults and most recent game, for pre-filling New game.
  Future<(GroupDefaults, Game?)> prefillData(String groupId);

  /// Creates a game with a client-generated [id], so a retry after a
  /// dropped connection can't create it twice. Returns the saved game
  /// (with the database's share per person). Throws [CreateGameFailure].
  Future<Game> createGame({
    required String id,
    required String groupId,
    required String turf,
    required DateTime kickoff,
    required int totalCostRupees,
    required int slots,
  });
}

enum CreateGameFailureKind { network, invalid, unknown }

class CreateGameFailure implements Exception {
  const CreateGameFailure(this.kind, [this.debugMessage]);

  final CreateGameFailureKind kind;
  final String? debugMessage;

  String get message => switch (kind) {
    CreateGameFailureKind.network =>
      "Couldn't reach the server. Check your connection and try again.",
    CreateGameFailureKind.invalid =>
      'Some details look wrong. Check them and try again.',
    CreateGameFailureKind.unknown => 'Something went wrong. Please try again.',
  };

  @override
  String toString() => 'CreateGameFailure($kind, $debugMessage)';
}
