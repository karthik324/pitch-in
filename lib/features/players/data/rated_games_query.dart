import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/results_ratings.dart';

/// The group's history for results-based ratings. Shared by the Players
/// and Teams repositories. Organizer only: `teams`, `results` and
/// `player_ratings` are all admin-only under RLS.
abstract final class RatedGamesQuery {
  /// Games with both saved teams and a result (`!inner` drops the rest).
  static Future<List<RatedGame>> fetch(
    SupabaseClient client,
    String groupId,
  ) async {
    final rows = await client
        .from('games')
        .select(
          'date_time, teams!inner(team_a, team_b), '
          'results!inner(score_a, score_b)',
        )
        .eq('group_id', groupId);
    return fromRows(rows);
  }

  /// Every rated player in the group: id → 1–10.
  static Future<Map<String, double>> manualRatings(
    SupabaseClient client,
    String groupId,
  ) async {
    final rows = await client
        .from('players')
        .select('id, player_ratings(manual_skill)')
        .eq('group_id', groupId);
    return manualFromRows(rows);
  }

  static List<RatedGame> fromRows(List<Map<String, dynamic>> rows) => [
    for (final r in rows)
      if (_one(r['teams']) case final t?)
        if (_one(r['results']) case final res?)
          RatedGame(
            kickoff: DateTime.parse(r['date_time'] as String),
            teamA: [...(t['team_a'] as List).cast<String>()],
            teamB: [...(t['team_b'] as List).cast<String>()],
            scoreA: (res['score_a'] as num).toInt(),
            scoreB: (res['score_b'] as num).toInt(),
          ),
  ];

  static Map<String, double> manualFromRows(
    List<Map<String, dynamic>> rows,
  ) => {
    for (final r in rows)
      if ((_one(r['player_ratings'])?['manual_skill'] as num?) case final s?)
        r['id'] as String: s.toDouble(),
  };

  // One-to-one embeds arrive as an object, null, or (older PostgREST) a
  // one-element list.
  static Map<String, dynamic>? _one(Object? v) => switch (v) {
    final Map<String, dynamic> m => m,
    final List l when l.isNotEmpty => l.first as Map<String, dynamic>,
    _ => null,
  };
}
