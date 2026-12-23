import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/game.dart';
import '../domain/games_repository.dart';
import '../domain/new_game.dart';
import 'game_mapper.dart';

class SupabaseGamesRepository implements GamesRepository {
  SupabaseGamesRepository(this._client);

  final SupabaseClient _client;

  /// Upcoming games + recent history is plenty for the home screen.
  static const _limit = 30;

  static const _gameColumns =
      'id, turf, date_time, total_cost, slots, share_per_person, status';

  @override
  Future<List<Game>> fetchGames(String groupId) async {
    // RLS limits all of this to groups the organizer administers.
    final rows = await _client
        .from('games')
        .select(
          '$_gameColumns, '
          'participations(id, player_id, role, state, payment_status), '
          'results(score_a, score_b)',
        )
        .eq('group_id', groupId)
        .order('date_time', ascending: false)
        .limit(_limit);
    return rows.map(GameMapper.fromRow).toList();
  }

  static var _channelSeq = 0;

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
        // A unique topic per listener: the Games and Players tabs both
        // follow the group, and two joins of one topic would clash.
        channel = _client
            .channel('group-changes:$groupId:${_channelSeq++}')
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

  @override
  Future<(GroupDefaults, Game?)> prefillData(String groupId) async {
    final results = await Future.wait([
      _client
          .from('groups')
          .select(
            'default_turf, default_kickoff_day, default_kickoff_time, '
            'default_players_per_side, default_cost',
          )
          .eq('id', groupId)
          .single(),
      _client
          .from('games')
          .select(_gameColumns)
          .eq('group_id', groupId)
          .order('date_time', ascending: false)
          .limit(1),
    ]);
    final g = results[0] as Map<String, dynamic>;
    final last = results[1] as List;
    return (
      GameMapper.defaultsFromRow(g),
      last.isEmpty
          ? null
          : GameMapper.fromRow(last.first as Map<String, dynamic>),
    );
  }

  @override
  Future<Game> createGame({
    required String id,
    required String groupId,
    required String turf,
    required DateTime kickoff,
    required int totalCostRupees,
    required int slots,
  }) async {
    try {
      final row = await _client
          .from('games')
          .insert({
            'id': id,
            'group_id': groupId,
            'turf': turf,
            'date_time': kickoff.toUtc().toIso8601String(),
            'total_cost': totalCostRupees,
            'slots': slots,
          })
          .select(_gameColumns)
          .single();
      return GameMapper.fromRow(row);
    } on PostgrestException catch (e) {
      // Same id already saved: an earlier attempt succeeded before the
      // connection dropped. That's a success, not a duplicate game.
      if (e.code == '23505') return _fetchOne(id);
      final invalid =
          e.code == '23514' ||
          e.code == '23502' ||
          (e.code?.startsWith('22') ?? false);
      throw CreateGameFailure(
        invalid ? CreateGameFailureKind.invalid : CreateGameFailureKind.unknown,
        '${e.code}: ${e.message}',
      );
    } on CreateGameFailure {
      rethrow;
    } catch (e) {
      throw CreateGameFailure(CreateGameFailureKind.network, '$e');
    }
  }

  Future<Game> _fetchOne(String id) async {
    try {
      final row = await _client
          .from('games')
          .select(_gameColumns)
          .eq('id', id)
          .single();
      return GameMapper.fromRow(row);
    } catch (e) {
      throw CreateGameFailure(CreateGameFailureKind.network, '$e');
    }
  }
}
