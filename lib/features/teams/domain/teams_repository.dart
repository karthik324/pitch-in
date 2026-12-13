import 'teams_data.dart';

/// Players, ratings and saved teams for the Teams screen. Organizer only.
abstract interface class TeamsRepository {
  /// Null if the game doesn't exist (or isn't the organizer's).
  Future<TeamsData?> fetch(String gameId);

  /// Fires when players join, drop out or swap in. Listeners re-fetch.
  Stream<void> changes(String gameId);

  /// Saves the teams and marks the game "teams made".
  Future<void> save(String gameId, SavedTeams teams);
}
