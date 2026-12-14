import 'package:equatable/equatable.dart';

import '../../games/domain/game.dart';

/// Everything the Teams screen needs for one game. Organizer only: includes
/// private skill ratings (RLS on `player_ratings`).
class TeamsData extends Equatable {
  const TeamsData({
    required this.gameId,
    required this.turf,
    required this.dateTime,
    required this.status,
    required this.players,
    required this.backups,
    required this.names,
    required this.replacements,
    this.saved,
  });

  final String gameId;
  final String turf;
  final DateTime dateTime;
  final GameStatus status;

  /// Confirmed, active players in join order. Only they are put in teams.
  final List<RosterPlayer> players;

  /// Backup names in line order (lineup card footer).
  final List<String> backups;

  /// Every player in the game by id, including dropouts (to say who left).
  final Map<String, String> names;

  /// Dropped player id → the player who took their slot.
  final Map<String, String> replacements;

  /// The last saved teams, if any.
  final SavedTeams? saved;

  @override
  List<Object?> get props => [
    gameId,
    turf,
    dateTime,
    status,
    players,
    backups,
    names,
    replacements,
    saved,
  ];
}

class RosterPlayer extends Equatable {
  const RosterPlayer({
    required this.playerId,
    required this.name,
    this.position,
    this.skill,
  });

  final String playerId;
  final String name;
  final Position? position;

  /// The 1–10 skill used for balancing: results-based once the player has
  /// enough games (PLAN.md §6), otherwise the organizer's private rating.
  /// Null if neither exists yet.
  final double? skill;

  @override
  List<Object?> get props => [playerId, name, position, skill];
}

/// Teams as stored in `public.teams`: player ids per side.
class SavedTeams extends Equatable {
  const SavedTeams({required this.blue, required this.white});

  final List<String> blue;
  final List<String> white;

  @override
  List<Object?> get props => [blue, white];
}
