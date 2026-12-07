import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/game.dart';
import '../domain/games_repository.dart';
import 'game_mapper.dart';

class SupabaseGamesRepository implements GamesRepository {
  SupabaseGamesRepository(this._client);

  final SupabaseClient _client;

  /// Upcoming games + recent history is plenty for the home screen.
  static const _limit = 30;

  @override
  Future<List<Game>> fetchGames(String groupId) async {
    // RLS limits all of this to groups the organizer administers.
    final rows = await _client
        .from('games')
        .select(
          'id, turf, date_time, total_cost, slots, share_per_person, status, '
          'participations(id, player_id, role, state, payment_status), '
          'results(score_a, score_b)',
        )
        .eq('group_id', groupId)
        .order('date_time', ascending: false)
        .limit(_limit);
    return rows.map(GameMapper.fromRow).toList();
  }

  @override
  Stream<void> changes(String groupId) {
    late final StreamController<void> out;
    RealtimeChannel? channel;

    void ping(PostgresChangePayload _) {
      if (!out.isClosed) out.add(null);
    }

    out = StreamController<void>(
      onListen: () {
        // postgres_changes respects RLS, so participations from other
        // groups never arrive here.
        channel = _client
            .channel('games-home:$groupId')
            .onPostgresChanges(
              event: PostgresChangeEvent.all,
              schema: 'public',
              table: 'games',
              filter: PostgresChangeFilter(
                type: PostgresChangeFilterType.eq,
                column: 'group_id',
                value: groupId,
              ),
              callback: ping,
            )
            .onPostgresChanges(
              event: PostgresChangeEvent.all,
              schema: 'public',
              table: 'participations',
              callback: ping,
            )
            .subscribe();
      },
      onCancel: () async {
        final c = channel;
        if (c != null) await _client.removeChannel(c);
      },
    );
    return out.stream;
  }
}
