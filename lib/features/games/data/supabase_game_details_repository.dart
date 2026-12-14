import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/game.dart';
import '../domain/game_details_repository.dart';
import 'game_mapper.dart';

class SupabaseGameDetailsRepository implements GameDetailsRepository {
  SupabaseGameDetailsRepository(this._client);

  final SupabaseClient _client;

  // participations has two foreign keys to players (player_id, replaced_by),
  // so each embed names its constraint.
  static const _select =
      'id, turf, date_time, total_cost, slots, share_per_person, status, '
      'participations(id, player_id, role, state, payment_status, position, '
      'joined_at, backup_order, dropped_at, late_dropout, replaced_by, '
      'player:players!participations_player_id_fkey(name, phone, user_id), '
      'replacement:players!participations_replaced_by_fkey(name)), '
      'results(score_a, score_b), teams(game_id)';

  @override
  Future<Game?> fetchGame(String gameId) async {
    final row = await _client
        .from('games')
        .select(_select)
        .eq('id', gameId)
        .maybeSingle();
    return row == null ? null : GameMapper.fromRow(row);
  }

  @override
  Stream<void> changes(String gameId) {
    late final StreamController<void> out;
    RealtimeChannel? channel;
    void ping(PostgresChangePayload _) {
      if (!out.isClosed) out.add(null);
    }

    out = StreamController<void>(
      onListen: () {
        channel = _client
            .channel('game-details:$gameId')
            .onPostgresChanges(
              event: PostgresChangeEvent.all,
              schema: 'public',
              table: 'participations',
              filter: PostgresChangeFilter(
                type: PostgresChangeFilterType.eq,
                column: 'game_id',
                value: gameId,
              ),
              callback: ping,
            )
            .onPostgresChanges(
              event: PostgresChangeEvent.update,
              schema: 'public',
              table: 'games',
              filter: PostgresChangeFilter(
                type: PostgresChangeFilterType.eq,
                column: 'id',
                value: gameId,
              ),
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
  Future<void> setPaymentStatus(
    String participationId,
    PaymentStatus status,
  ) async {
    await _client
        .from('participations')
        .update({'payment_status': GameMapper.paymentStatusToDb(status)})
        .eq('id', participationId);
  }

  @override
  Future<void> swapIn({
    required String droppedId,
    required String backupId,
  }) async {
    await _client.rpc<void>(
      'swap_in_backup',
      params: {'p_dropped_id': droppedId, 'p_backup_id': backupId},
    );
  }

  @override
  Future<void> saveResult(
    String gameId, {
    required int blue,
    required int white,
  }) async {
    await _client.from('results').upsert({
      'game_id': gameId,
      'score_a': blue,
      'score_b': white,
    });
    // Settled games stay settled.
    await _client
        .from('games')
        .update({'status': 'played'})
        .eq('id', gameId)
        .inFilter('status', ['open', 'full', 'teams_made']);
  }

  @override
  Future<void> removeResult(String gameId) async {
    await _client.from('results').delete().eq('game_id', gameId);
    final g = await _client
        .from('games')
        .select('slots, status, teams(game_id), participations(role, state)')
        .eq('id', gameId)
        .single();
    if (g['status'] != 'played') return;
    final confirmed = ((g['participations'] as List?) ?? const [])
        .where((p) => p['role'] == 'confirmed' && p['state'] == 'active')
        .length;
    final status = g['teams'] != null
        ? 'teams_made'
        : confirmed >= (g['slots'] as num)
        ? 'full'
        : 'open';
    await _client.from('games').update({'status': status}).eq('id', gameId);
  }

  @override
  Future<void> dropOut({required String gameId, required String phone}) async {
    await _client.rpc<void>(
      'drop_out',
      params: {'p_game_id': gameId, 'p_phone': phone},
    );
  }
}
