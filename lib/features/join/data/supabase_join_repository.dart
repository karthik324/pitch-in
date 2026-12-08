import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:team_balancer/team_balancer.dart';

import '../domain/join_page_data.dart';
import '../domain/join_repository.dart';
import 'join_mapper.dart';

class SupabaseJoinRepository implements JoinRepository {
  SupabaseJoinRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<JoinPageData?> fetch(String gameId, {String? phone}) async {
    final json = await _call<Map<String, dynamic>?>('get_join_page', {
      'p_game_id': gameId,
      'p_phone': phone,
    });
    return json == null ? null : JoinMapper.fromJson(json);
  }

  // The join page is anonymous, so it can't use postgres_changes (RLS hides
  // the rows). A database trigger broadcasts a content-free "changed" ping on
  // the public topic `game:<id>` instead.
  @override
  Stream<void> changes(String gameId) {
    late final StreamController<void> out;
    RealtimeChannel? channel;
    out = StreamController<void>(
      onListen: () {
        channel = _client
            .channel('game:$gameId')
            .onBroadcast(
              event: 'changed',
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
  Future<void> join({
    required String gameId,
    required String name,
    required String phone,
    required Position position,
  }) => _call<void>('join_game', {
    'p_game_id': gameId,
    'p_name': name,
    'p_phone': phone,
    'p_position': position.code,
  });

  @override
  Future<void> dropOut({required String gameId, required String phone}) =>
      _call<void>('drop_out', {'p_game_id': gameId, 'p_phone': phone});

  @override
  Future<void> claimPayment({required String gameId, required String phone}) =>
      _call<void>('claim_payment', {'p_game_id': gameId, 'p_phone': phone});

  Future<T> _call<T>(String fn, Map<String, dynamic> params) async {
    try {
      return await _client.rpc<T>(fn, params: params);
    } on PostgrestException catch (e) {
      debugPrint('$fn failed: ${e.code} ${e.message}');
      throw JoinFailure(failureKind(e.code, e.message), e);
    } catch (e) {
      // Offline, timeouts, CORS: nothing reached the database.
      debugPrint('$fn failed: $e');
      throw JoinFailure(JoinFailureKind.network, e);
    }
  }

  /// Error codes raised by the join functions (see the migration).
  @visibleForTesting
  static JoinFailureKind failureKind(String? code, String message) {
    if (message.contains('game_closed')) return JoinFailureKind.closed;
    if (message.contains('game_not_found')) return JoinFailureKind.notFound;
    if (message.contains('not_joined')) return JoinFailureKind.notJoined;
    if (message.contains('invalid_')) return JoinFailureKind.invalid;
    // A malformed id in the link ("invalid input syntax for type uuid").
    if (code == '22P02') return JoinFailureKind.notFound;
    return JoinFailureKind.unknown;
  }
}
