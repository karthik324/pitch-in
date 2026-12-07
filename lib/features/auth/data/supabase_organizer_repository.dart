import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/organizer_repository.dart';

class SupabaseOrganizerRepository implements OrganizerRepository {
  SupabaseOrganizerRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<bool> hasGroup() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return false;
    // RLS only returns admin rows for groups this user administers.
    final rows = await _client
        .from('group_admins')
        .select('group_id')
        .eq('user_id', userId)
        .limit(1);
    return rows.isNotEmpty;
  }
}
