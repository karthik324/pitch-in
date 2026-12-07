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

  @override
  Future<String> createGroup({
    required String groupName,
    required String name,
    required String phone,
  }) async {
    try {
      final id = await _client.rpc<String>(
        'create_group',
        params: {'p_group_name': groupName, 'p_name': name, 'p_phone': phone},
      );
      return id;
    } on PostgrestException catch (e) {
      // 23514 check violation, 23502 not null, 22xxx bad input: our values
      // didn't pass the database's rules.
      final invalid =
          e.code == '23514' ||
          e.code == '23502' ||
          (e.code?.startsWith('22') ?? false);
      throw SetupFailure(
        invalid ? SetupFailureKind.invalid : SetupFailureKind.unknown,
        '${e.code}: ${e.message}',
      );
    } on AuthException catch (e) {
      throw SetupFailure(SetupFailureKind.unknown, e.message);
    } catch (e) {
      // SocketException / ClientException / timeouts.
      throw SetupFailure(SetupFailureKind.network, '$e');
    }
  }
}
