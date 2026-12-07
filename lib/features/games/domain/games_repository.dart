import 'game.dart';

abstract interface class GamesRepository {
  /// The group's games with their participations and results: all upcoming
  /// games plus the most recent past ones.
  Future<List<Game>> fetchGames(String groupId);

  /// Fires (with no data) whenever a game or participation in the group
  /// changes, e.g. a player joins from the web link. Listeners re-fetch.
  Stream<void> changes(String groupId);
}
