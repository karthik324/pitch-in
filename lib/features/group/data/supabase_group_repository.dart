import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../games/data/game_mapper.dart';
import '../../games/domain/game.dart';
import '../../games/domain/new_game.dart';
import '../domain/group_repository.dart';
import '../domain/group_settings.dart';

class SupabaseGroupRepository implements GroupRepository {
  SupabaseGroupRepository(this._client);

  final SupabaseClient _client;
  final _renamed =
      StreamController<({String groupId, String name})>.broadcast();

  static const _defaultColumns =
      'default_turf, default_kickoff_day, default_kickoff_time, '
      'default_players_per_side, default_cost';

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw StateError('Not signed in');
    return id;
  }

  @override
  Future<CurrentGroup> currentGroup() async {
    final userId = _userId;
    final admin = await _client
        .from('group_admins')
        .select('group_id, groups(name)')
        .eq('user_id', userId)
        .order('created_at')
        .limit(1)
        .single();
    final groupId = admin['group_id'] as String;
    final group = admin['groups'] as Map<String, dynamic>;

    final me = await _client
        .from('players')
        .select('name')
        .eq('group_id', groupId)
        .eq('user_id', userId)
        .maybeSingle();

    return CurrentGroup(
      id: groupId,
      name: group['name'] as String,
      organizerName: me?['name'] as String?,
    );
  }

  @override
  Future<GroupSettings> fetchSettings(String groupId) async {
    final userId = _userId;
    final results = await Future.wait([
      _client
          .from('groups')
          // players(count): PostgREST's embedded row count.
          .select(
            'id, name, $_defaultColumns, late_dropout_hours, players(count)',
          )
          .eq('id', groupId)
          .isFilter('players.removed_at', null)
          .single(),
      _client
          .from('players')
          .select('id, name, phone')
          .eq('group_id', groupId)
          .eq('user_id', userId)
          .maybeSingle(),
    ]);
    final g = results[0]!;
    final me = results[1];
    return GroupMapper.fromRows(g, me);
  }

  @override
  Future<void> rename(String groupId, String name) async {
    final trimmed = name.trim();
    await _guard(
      () => _client.from('groups').update({'name': trimmed}).eq('id', groupId),
    );
    _renamed.add((groupId: groupId, name: trimmed));
  }

  @override
  Future<void> saveDefaults(String groupId, GroupDefaults defaults) => _guard(
    () => _client
        .from('groups')
        .update(GameMapper.defaultsToRow(defaults))
        .eq('id', groupId),
  );

  @override
  Future<void> saveLateDropout(String groupId, int hours) => _guard(
    () => _client
        .from('groups')
        .update({'late_dropout_hours': hours})
        .eq('id', groupId),
  );

  @override
  Stream<({String groupId, String name})> get renamed => _renamed.stream;

  Future<void> _guard(Future<void> Function() run) async {
    try {
      await run();
    } on PostgrestException catch (e) {
      debugPrint('Group update failed: ${e.code} ${e.message}');
      throw const GroupFailure();
    } catch (e) {
      debugPrint('Group update failed: $e');
      throw const GroupFailure(network: true);
    }
  }
}

/// Postgres rows → [GroupSettings]; separate so it's unit-tested.
abstract final class GroupMapper {
  static GroupSettings fromRows(
    Map<String, dynamic> group,
    Map<String, dynamic>? me,
  ) {
    final counts = group['players'];
    final count = counts is List && counts.isNotEmpty
        ? ((counts.first as Map)['count'] as num).toInt()
        : 0;
    return GroupSettings(
      id: group['id'] as String,
      name: group['name'] as String,
      playerCount: count,
      defaults: GameMapper.defaultsFromRow(group),
      myPlayerId: me?['id'] as String?,
      myName: me?['name'] as String?,
      myPhone: me?['phone'] as String?,
      lateDropoutHours:
          (group['late_dropout_hours'] as num?)?.toInt() ??
          kDefaultLateDropoutHours,
    );
  }
}
