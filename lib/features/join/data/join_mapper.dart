import '../../games/data/game_mapper.dart';
import '../../games/domain/game.dart';
import '../domain/join_page_data.dart';

/// `get_join_page` JSON → domain. Kept apart from the repository so it's
/// unit-tested without a client.
abstract final class JoinMapper {
  static JoinPageData fromJson(Map<String, dynamic> json) {
    final g = json['game'] as Map<String, dynamic>;
    final me = json['me'] as Map<String, dynamic>?;
    final parts = (json['participants'] as List?) ?? const [];
    return JoinPageData(
      game: JoinGame(
        id: g['id'] as String,
        turf: g['turf'] as String,
        dateTime: DateTime.parse(g['date_time'] as String).toLocal(),
        slots: (g['slots'] as num).toInt(),
        sharePerPerson: GameMapper.toPaise(g['share_per_person']),
        status: GameMapper.gameStatusFromDb(g['status'] as String),
        lateDropoutHours:
            (g['late_dropout_hours'] as num?)?.toInt() ??
            kDefaultLateDropoutHours,
      ),
      groupName: json['group_name'] as String? ?? '',
      organizerName: _nonBlank(json['organizer_name']),
      players: [
        for (final p in parts.cast<Map<String, dynamic>>())
          JoinPlayer(
            participationId: p['participation_id'] as String,
            name: p['name'] as String,
            position: _position(p['position']),
            role: _role(p['role']),
            backupOrder: (p['backup_order'] as num?)?.toInt(),
          ),
      ],
      me: me == null
          ? null
          : MyEntry(
              participationId: me['participation_id'] as String,
              name: me['name'] as String,
              position: _position(me['position']),
              role: _role(me['role']),
              state: _state(me['state']),
              paymentStatus: GameMapper.paymentStatusFromDb(
                me['payment_status'] as String?,
              ),
              backupOrder: (me['backup_order'] as num?)?.toInt(),
              lateDropout: me['late_dropout'] as bool? ?? false,
            ),
    );
  }

  static String? _nonBlank(Object? v) {
    final s = (v as String?)?.trim();
    return s == null || s.isEmpty ? null : s;
  }

  static Position? _position(Object? v) =>
      v is String ? Position.fromCode(v) : null;

  static ParticipationRole _role(Object? v) =>
      v == 'backup' ? ParticipationRole.backup : ParticipationRole.confirmed;

  static ParticipationState _state(Object? v) => switch (v) {
    'dropped' => ParticipationState.dropped,
    'replaced' => ParticipationState.replaced,
    _ => ParticipationState.active,
  };
}
