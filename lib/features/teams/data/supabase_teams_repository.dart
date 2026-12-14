import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../players/data/rated_games_query.dart';
import '../../players/domain/results_ratings.dart';
import '../domain/teams_data.dart';
import '../domain/teams_repository.dart';
import 'teams_mapper.dart';

class SupabaseTeamsRepository implements TeamsRepository {
  SupabaseTeamsRepository(this._client);

  final SupabaseClient _client;

  static const _select =
      'id, group_id, turf, date_time, status, '
      'participations(player_id, role, state, position, joined_at, '
      'backup_order, replaced_by, '
      'player:players!participations_player_id_fkey(name, '
      'player_ratings(manual_skill))), '
      'teams(team_a, team_b)';

  @override
  Future<TeamsData?> fetch(String gameId) async {
    final row = await _client
        .from('games')
        .select(_select)
        .eq('id', gameId)
        .maybeSingle();
    if (row == null) return null;
    final groupId = row['group_id'] as String;
    final (games, manual) = await (
      RatedGamesQuery.fetch(_client, groupId),
      RatedGamesQuery.manualRatings(_client, groupId),
    ).wait;
    return TeamsMapper.fromRow(
      row,
      // Only earlier games: this game's own result never shapes its teams.
      elo: resultsRatings(
        games,
        manual: manual,
        before: DateTime.parse(row['date_time'] as String),
      ),
    );
  }

  @override
  Stream<void> changes(String gameId) {
    late final StreamController<void> out;
    RealtimeChannel? channel;
    out = StreamController<void>(
      onListen: () {
        channel = _client
            .channel('teams:$gameId')
            .onPostgresChanges(
              event: PostgresChangeEvent.all,
              schema: 'public',
              table: 'participations',
              filter: PostgresChangeFilter(
                type: PostgresChangeFilterType.eq,
                column: 'game_id',
                value: gameId,
              ),
              callback: (_) {
                if (!out.isClosed) out.add(null);
              },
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

  @override
  Future<void> save(String gameId, SavedTeams teams) async {
    await _client.from('teams').upsert({
      'game_id': gameId,
      'team_a': teams.blue,
      'team_b': teams.white,
    });
    // Later statuses (played, settled) are left alone.
    await _client
        .from('games')
        .update({'status': 'teams_made'})
        .eq('id', gameId)
        .inFilter('status', ['open', 'full']);
  }
}
