import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../games/domain/game.dart';
import '../domain/group_player.dart';
import '../domain/player_stats.dart';
import '../domain/players_repository.dart';
import '../domain/results_ratings.dart';
import 'players_mapper.dart';
import 'rated_games_query.dart';

class SupabasePlayersRepository implements PlayersRepository {
  SupabasePlayersRepository(this._client, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final SupabaseClient _client;
  final DateTime Function() _now;
  final _edited = StreamController<PlayerEdit>.broadcast();

  static const _select =
      'id, name, phone, preferred_position, user_id, removed_at, '
      'player_ratings(manual_skill), '
      'participations!participations_player_id_fkey(game_id, role, state, '
      'game:games(date_time))';

  @override
  Future<List<GroupPlayer>> fetchPlayers(String groupId) => _guard(() async {
    final rows = await _client
        .from('players')
        .select(_select)
        .eq('group_id', groupId);
    final now = _now();
    return [for (final r in rows) PlayersMapper.fromRow(r, now: now)];
  });

  @override
  Future<List<RatedGame>> fetchRatedGames(String groupId) =>
      _guard(() => RatedGamesQuery.fetch(_client, groupId));

  @override
  Future<List<PastGame>> fetchPastGames(String groupId) => _guard(() async {
    final rows = await _client
        .from('games')
        .select('id, date_time')
        .eq('group_id', groupId)
        .lt('date_time', _now().toUtc().toIso8601String());
    return [
      for (final r in rows)
        PastGame(
          id: r['id'] as String,
          kickoff: DateTime.parse(r['date_time'] as String),
        ),
    ];
  });

  @override
  Future<void> setRating(String playerId, int? rating) => _guard(
    () => _client.from('player_ratings').upsert({
      'player_id': playerId,
      'manual_skill': rating,
    }),
  );

  @override
  Future<void> setPosition(String playerId, Position position) => _guard(
    () => _client
        .from('players')
        .update({'preferred_position': position.code})
        .eq('id', playerId),
  );

  @override
  Future<AddedPlayer> addPlayer({
    required String groupId,
    required String name,
    String? phone,
    Position? position,
    int? rating,
  }) => _guard(() async {
    if (phone != null) {
      final back = await _client
          .from('players')
          .update({'removed_at': null})
          .eq('group_id', groupId)
          .eq('phone', phone)
          .not('removed_at', 'is', null)
          .select(_select)
          .maybeSingle();
      if (back != null) {
        if (rating != null) await setRating(back['id'] as String, rating);
        final p = PlayersMapper.fromRow(back, now: _now());
        return (
          player: rating == null ? p : p.copyWith(rating: () => rating),
          restored: true,
        );
      }
    }
    final row = await _client
        .from('players')
        .insert({
          'group_id': groupId,
          'name': name,
          'phone': phone,
          'preferred_position': position?.code,
        })
        .select('id')
        .single();
    final id = row['id'] as String;
    if (rating != null) await setRating(id, rating);
    return (
      player: GroupPlayer(
        id: id,
        name: name,
        phone: phone,
        position: position,
        rating: rating,
      ),
      restored: false,
    );
  });

  @override
  Future<void> removePlayer(String playerId) => _guard(
    () => _client
        .from('players')
        .update({'removed_at': _now().toUtc().toIso8601String()})
        .eq('id', playerId),
  );

  @override
  Future<void> restorePlayer(String playerId) => _guard(
    () =>
        _client.from('players').update({'removed_at': null}).eq('id', playerId),
  );

  @override
  Future<void> deletePlayer(String playerId) => _guard(() async {
    final rows = await _client
        .from('players')
        .delete()
        .eq('id', playerId)
        .select('id');
    // RLS filters out a row it won't delete (they've played since).
    if (rows.isEmpty) throw const PlayersFailure(PlayersFailureKind.unknown);
  });

  @override
  Future<void> updatePlayer(
    String playerId, {
    required String name,
    String? phone,
  }) async {
    final row = await _guard(
      () => _client
          .from('players')
          .update({'name': name, 'phone': phone})
          .eq('id', playerId)
          .select('user_id')
          .single(),
    );
    final me = _client.auth.currentUser?.id;
    _edited.add((
      id: playerId,
      name: name,
      phone: phone,
      isMe: me != null && row['user_id'] == me,
    ));
  }

  @override
  Stream<PlayerEdit> get edited => _edited.stream;

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on PlayersFailure {
      rethrow;
    } on PostgrestException catch (e) {
      debugPrint('Players request failed: ${e.code} ${e.message}');
      // unique (group_id, phone)
      if (e.code == '23505') {
        throw PlayersFailure(PlayersFailureKind.duplicatePhone, e);
      }
      throw PlayersFailure(PlayersFailureKind.unknown, e);
    } catch (e) {
      debugPrint('Players request failed: $e');
      throw PlayersFailure(PlayersFailureKind.network, e);
    }
  }
}
