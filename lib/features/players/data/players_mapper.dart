import '../../games/domain/game.dart';
import '../domain/group_player.dart';

/// `players` row (with rating and participations) → [GroupPlayer].
abstract final class PlayersMapper {
  static GroupPlayer fromRow(
    Map<String, dynamic> row, {
    required DateTime now,
  }) {
    final parts = ((row['participations'] as List?) ?? const [])
        .cast<Map<String, dynamic>>();
    final played = {
      for (final p in parts)
        if (p['role'] == 'confirmed' &&
            p['state'] == 'active' &&
            _kickoff(p)?.isBefore(now) == true)
          if (p['game_id'] case final String id) id,
    };
    final pos = row['preferred_position'];
    return GroupPlayer(
      id: row['id'] as String,
      name: row['name'] as String,
      phone: row['phone'] as String?,
      position: pos is String ? Position.fromCode(pos) : null,
      rating: _rating(row['player_ratings']),
      gamesPlayed: played.length,
      playedGameIds: played,
      isOrganizer: row['user_id'] != null,
      hasHistory: parts.isNotEmpty,
      removed: row['removed_at'] != null,
    );
  }

  static DateTime? _kickoff(Map<String, dynamic> part) {
    final game = part['game'] as Map<String, dynamic>?;
    return DateTime.tryParse(game?['date_time'] as String? ?? '');
  }

  // One-to-one: an object, null, or (older PostgREST) a one-element list.
  static int? _rating(Object? r) {
    final row = switch (r) {
      final Map<String, dynamic> m => m,
      final List l when l.isNotEmpty => l.first as Map<String, dynamic>,
      _ => null,
    };
    return (row?['manual_skill'] as num?)?.round();
  }
}
