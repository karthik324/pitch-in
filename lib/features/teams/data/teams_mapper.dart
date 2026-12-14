import '../../games/data/game_mapper.dart';
import '../../games/domain/game.dart';
import '../../players/domain/results_ratings.dart';
import '../domain/teams_data.dart';

/// Postgres row → [TeamsData]. Kept apart from the repository so it's
/// unit-tested without a client.
abstract final class TeamsMapper {
  /// [elo]: results-based ratings from games before this one. A player
  /// with [kEloMinGames] or more is balanced on that instead of the manual
  /// rating.
  static TeamsData fromRow(
    Map<String, dynamic> row, {
    Map<String, EloRating> elo = const {},
  }) {
    final parts = ((row['participations'] as List?) ?? const [])
        .cast<Map<String, dynamic>>();

    String nameOf(Map<String, dynamic> p) =>
        (p['player'] as Map<String, dynamic>?)?['name'] as String? ?? '?';

    final confirmed =
        parts
            .where((p) => p['role'] == 'confirmed' && p['state'] == 'active')
            .toList()
          ..sort((a, b) => _time(a).compareTo(_time(b)));
    final backups =
        parts
            .where((p) => p['role'] == 'backup' && p['state'] == 'active')
            .toList()
          ..sort(
            (a, b) => ((a['backup_order'] as num?) ?? 0).compareTo(
              (b['backup_order'] as num?) ?? 0,
            ),
          );

    return TeamsData(
      gameId: row['id'] as String,
      turf: row['turf'] as String,
      dateTime: DateTime.parse(row['date_time'] as String).toLocal(),
      status: GameMapper.gameStatusFromDb(row['status'] as String),
      players: [
        for (final p in confirmed)
          RosterPlayer(
            playerId: p['player_id'] as String,
            name: nameOf(p),
            position: p['position'] is String
                ? Position.fromCode(p['position'] as String)
                : null,
            skill: balanceSkill(
              manual: _skill(p['player']),
              elo: elo[p['player_id']],
            ),
          ),
      ],
      backups: [for (final p in backups) nameOf(p)],
      names: {for (final p in parts) p['player_id'] as String: nameOf(p)},
      replacements: {
        for (final p in parts)
          if (p['replaced_by'] is String)
            p['player_id'] as String: p['replaced_by'] as String,
      },
      saved: _saved(row['teams']),
    );
  }

  static DateTime _time(Map<String, dynamic> p) =>
      DateTime.tryParse(p['joined_at'] as String? ?? '') ?? DateTime(2000);

  // player_ratings is one-to-one with players: an object, null, or (older
  // PostgREST) a one-element list.
  static double? _skill(Object? player) {
    final r = (player as Map<String, dynamic>?)?['player_ratings'];
    final row = switch (r) {
      final Map<String, dynamic> m => m,
      final List l when l.isNotEmpty => l.first as Map<String, dynamic>,
      _ => null,
    };
    return (row?['manual_skill'] as num?)?.toDouble();
  }

  static SavedTeams? _saved(Object? t) {
    final row = switch (t) {
      final Map<String, dynamic> m => m,
      final List l when l.isNotEmpty => l.first as Map<String, dynamic>,
      _ => null,
    };
    if (row == null) return null;
    return SavedTeams(
      blue: (row['team_a'] as List).cast<String>(),
      white: (row['team_b'] as List).cast<String>(),
    );
  }
}
