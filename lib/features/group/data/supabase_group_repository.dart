import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/group_repository.dart';

class SupabaseGroupRepository implements GroupRepository {
  SupabaseGroupRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<CurrentGroup> currentGroup() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('Not signed in');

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
}
