import '../domain/game.dart';
import '../domain/new_game.dart';

/// Postgres row → domain. Kept separate from the repository so it's
/// unit-tested without a client.
abstract final class GameMapper {
  static Game fromRow(Map<String, dynamic> row) {
    final parts = (row['participations'] as List?) ?? const [];
    return Game(
      id: row['id'] as String,
      turf: row['turf'] as String,
      dateTime: DateTime.parse(row['date_time'] as String).toLocal(),
      totalCost: toPaise(row['total_cost']),
      slots: (row['slots'] as num).toInt(),
      sharePerPerson: toPaise(row['share_per_person']),
      status: gameStatusFromDb(row['status'] as String),
      participations: [
        for (final p in parts.cast<Map<String, dynamic>>()) _participation(p),
      ],
      result: _result(row['results']),
      hasTeams: switch (row['teams']) {
        Map() => true,
        final List l => l.isNotEmpty,
        _ => false,
      },
    );
  }

  /// groups.default_* → [GroupDefaults]. The database stores the weekday as
  /// 0 = Sunday … 6 = Saturday; Dart uses 1 = Monday … 7 = Sunday.
  static GroupDefaults defaultsFromRow(Map<String, dynamic> g) {
    final day = (g['default_kickoff_day'] as num?)?.toInt();
    final time = g['default_kickoff_time'] as String?; // "07:00:00"
    final parts = time?.split(':');
    final cost = g['default_cost'];
    final turf = (g['default_turf'] as String?)?.trim();
    return GroupDefaults(
      turf: turf == null || turf.isEmpty ? null : turf,
      weekday: day == null ? null : (day == 0 ? DateTime.sunday : day),
      kickoff: parts == null || parts.length < 2
          ? null
          : Kickoff(int.parse(parts[0]), int.parse(parts[1])),
      playersPerSide: (g['default_players_per_side'] as num?)?.toInt(),
      costRupees: cost == null ? null : toPaise(cost) ~/ 100,
    );
  }

  /// [GroupDefaults] → groups.default_* (the reverse of [defaultsFromRow]).
  /// Unset fields become null, which clears them.
  static Map<String, dynamic> defaultsToRow(GroupDefaults d) {
    String two(int n) => n.toString().padLeft(2, '0');
    final k = d.kickoff;
    final turf = d.turf?.trim();
    return {
      'default_turf': turf == null || turf.isEmpty ? null : turf,
      'default_kickoff_day': d.weekday == null ? null : d.weekday! % 7,
      'default_kickoff_time': k == null
          ? null
          : '${two(k.hour)}:${two(k.minute)}:00',
      'default_players_per_side': d.playersPerSide,
      'default_cost': d.costRupees,
    };
  }

  /// numeric(10,2) arrives as a JSON number (or string): 171.43 → 17143.
  static int toPaise(Object? value) => switch (value) {
    final num n => (n * 100).round(),
    final String s => (double.parse(s) * 100).round(),
    _ => 0,
  };

  static Participation _participation(Map<String, dynamic> p) {
    // Present only when the query embeds them (game details).
    final player = p['player'] as Map<String, dynamic>?;
    final replacement = p['replacement'] as Map<String, dynamic>?;
    final position = p['position'] as String?;
    DateTime? time(String key) {
      final v = p[key] as String?;
      return v == null ? null : DateTime.parse(v).toLocal();
    }

    return Participation(
      id: p['id'] as String,
      playerId: p['player_id'] as String,
      role: p['role'] == 'backup'
          ? ParticipationRole.backup
          : ParticipationRole.confirmed,
      state: switch (p['state']) {
        'dropped' => ParticipationState.dropped,
        'replaced' => ParticipationState.replaced,
        _ => ParticipationState.active,
      },
      paymentStatus: paymentStatusFromDb(p['payment_status'] as String?),
      name: player?['name'] as String?,
      position: position == null ? null : Position.fromCode(position),
      phone: player?['phone'] as String?,
      isOrganizer: player?['user_id'] != null,
      joinedAt: time('joined_at'),
      backupOrder: (p['backup_order'] as num?)?.toInt(),
      droppedAt: time('dropped_at'),
      lateDropout: p['late_dropout'] as bool? ?? false,
      replacedBy: p['replaced_by'] as String?,
      replacedByName: replacement?['name'] as String?,
    );
  }

  static PaymentStatus paymentStatusFromDb(String? s) => switch (s) {
    'claimed' => PaymentStatus.claimed,
    'confirmed' => PaymentStatus.confirmed,
    'not_owed' => PaymentStatus.notOwed,
    _ => PaymentStatus.unpaid,
  };

  static String paymentStatusToDb(PaymentStatus s) => switch (s) {
    PaymentStatus.unpaid => 'unpaid',
    PaymentStatus.claimed => 'claimed',
    PaymentStatus.confirmed => 'confirmed',
    PaymentStatus.notOwed => 'not_owed',
  };

  static GameStatus gameStatusFromDb(String s) => switch (s) {
    'full' => GameStatus.full,
    'teams_made' => GameStatus.teamsMade,
    'played' => GameStatus.played,
    'settled' => GameStatus.settled,
    _ => GameStatus.open,
  };

  // results is one-to-one with games; PostgREST returns an object, but an
  // array is handled too.
  static GameResult? _result(Object? r) {
    final row = switch (r) {
      final Map<String, dynamic> m => m,
      final List l when l.isNotEmpty => l.first as Map<String, dynamic>,
      _ => null,
    };
    if (row == null) return null;
    return GameResult(
      scoreA: (row['score_a'] as num).toInt(),
      scoreB: (row['score_b'] as num).toInt(),
    );
  }
}
