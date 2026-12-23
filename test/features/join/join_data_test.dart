import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_in/features/games/domain/game.dart';
import 'package:pitch_in/features/join/data/join_mapper.dart';
import 'package:pitch_in/features/join/data/supabase_join_repository.dart';
import 'package:pitch_in/features/join/domain/join_page_data.dart';
import 'package:pitch_in/features/join/domain/join_repository.dart';
import 'package:pitch_in/features/join/presentation/join_copy.dart';

Map<String, dynamic> json({
  Map<String, dynamic>? me,
  List? participants,
  int? lateHours,
}) => {
  'game': {
    'id': 'g1',
    'turf': 'Machaxi',
    'date_time': '2026-12-12T14:30:00+00:00',
    'slots': 16,
    'share_per_person': 188,
    'status': 'open',
    'late_dropout_hours': ?lateHours,
  },
  'group_name': 'Sunday Ballers',
  'organizer_name': 'Karthik',
  'participants': participants ?? [],
  'me': me,
};

Map<String, dynamic> row(String id, String name, String role, {int? order}) => {
  'participation_id': id,
  'name': name,
  'position': 'MID',
  'role': role,
  'backup_order': order,
  'payment_status': 'unpaid',
};

JoinPageData data({
  List<Map<String, dynamic>> backups = const [],
  Map<String, dynamic>? me,
  int? lateHours,
}) => JoinMapper.fromJson(
  json(
    participants: [row('a', 'Karthik', 'confirmed'), ...backups],
    me: me,
    lateHours: lateHours,
  ),
);

Map<String, dynamic> me({
  String role = 'confirmed',
  String state = 'active',
  String pay = 'unpaid',
}) => {
  'participation_id': 'm',
  'player_id': 'pl',
  'name': 'Rohan',
  'position': 'FWD',
  'role': role,
  'backup_order': role == 'backup' ? 2 : null,
  'state': state,
  'late_dropout': false,
  'payment_status': pay,
};

void main() {
  group('JoinMapper', () {
    test('reads get_join_page', () {
      final d = JoinMapper.fromJson(
        json(
          participants: [
            row('a', 'Karthik', 'confirmed'),
            row('c', 'Zed', 'backup', order: 2),
            row('b', 'Arjun', 'backup', order: 1),
          ],
          me: me(role: 'backup', pay: 'not_owed'),
        ),
      );
      expect(d.game.sharePerPerson, 18800);
      expect(d.game.playersPerSide, 8);
      expect(d.game.dateTime, DateTime.utc(2026, 12, 12, 14, 30).toLocal());
      expect(d.organizerName, 'Karthik');
      expect(d.confirmed.map((p) => p.name), ['Karthik']);
      expect(d.backups.map((p) => p.name), ['Arjun', 'Zed']);
      expect(d.slotsLeft, 15);
      expect(d.game.lateDropoutHours, 12); // older function: the default
      expect(JoinMapper.fromJson(json(lateHours: 6)).game.lateDropoutHours, 6);
      expect(d.joinsAsBackup, isTrue);
      expect(d.me!.isBackup, isTrue);
      expect(d.me!.position, Position.fwd);
      expect(d.me!.paymentStatus, PaymentStatus.notOwed);
    });

    test('no organizer name and no entry', () {
      final j = json()..['organizer_name'] = ' ';
      final d = JoinMapper.fromJson(j);
      expect(d.organizerName, isNull);
      expect(d.me, isNull);
      expect(d.joinsAsBackup, isFalse);
    });
  });

  test('database errors map to failure kinds', () {
    JoinFailureKind k(String m, [String? code]) =>
        SupabaseJoinRepository.failureKind(code, m);
    expect(k('game_closed'), JoinFailureKind.closed);
    expect(k('game_not_found'), JoinFailureKind.notFound);
    expect(k('not_joined'), JoinFailureKind.notJoined);
    expect(k('invalid_phone'), JoinFailureKind.invalid);
    expect(
      k('invalid input syntax for type uuid', '22P02'),
      JoinFailureKind.notFound,
    );
    expect(k('boom'), JoinFailureKind.unknown);
  });

  group('JoinGame', () {
    final kickoff = DateTime(2026, 12, 12, 20);
    JoinGame game([GameStatus s = GameStatus.open, int lateHours = 12]) =>
        JoinGame(
          id: 'g',
          turf: 't',
          dateTime: kickoff,
          slots: 16,
          sharePerPerson: 100,
          status: s,
          lateDropoutHours: lateHours,
        );

    test('closes at kickoff or once played', () {
      expect(
        game().isClosed(kickoff.subtract(const Duration(minutes: 1))),
        isFalse,
      );
      expect(game().isClosed(kickoff), isTrue);
      expect(game(GameStatus.played).isClosed(DateTime(2026)), isTrue);
      expect(game(GameStatus.teamsMade).isClosed(DateTime(2026)), isFalse);
    });

    test('a dropout is late inside the group\'s window', () {
      DateTime before(int h) => kickoff.subtract(Duration(hours: h));
      expect(game().wouldBeLateDropout(before(13)), isFalse);
      expect(game().wouldBeLateDropout(before(11)), isTrue);
      final six = game(GameStatus.open, 6);
      expect(six.wouldBeLateDropout(before(7)), isFalse);
      expect(six.wouldBeLateDropout(before(5)), isTrue);
      final off = game(GameStatus.open, 0);
      expect(
        off.wouldBeLateDropout(kickoff.subtract(const Duration(minutes: 1))),
        isFalse,
      );
    });
  });

  group('JoinCopy', () {
    final early = DateTime(2026, 12, 10);
    final late = DateTime(2026, 12, 12, 19);

    test('dropping out with nobody waiting: still owes', () {
      expect(
        JoinCopy.dropOutConsequence(data(me: me()), early),
        "You'll still owe ₹188 unless someone takes your slot. "
        'Try to find a replacement.',
      );
    });

    test('one backup takes the slot', () {
      final d = data(
        me: me(),
        backups: [row('b', 'Arjun', 'backup', order: 1)],
      );
      expect(
        JoinCopy.dropOutConsequence(d, early),
        "Arjun is the backup, so they'll take your slot and you won't owe "
        'anything.',
      );
    });

    test('several backups: the organizer chooses; late is flagged', () {
      final d = data(
        me: me(),
        backups: [
          row('b', 'Arjun', 'backup', order: 1),
          row('c', 'Zed', 'backup', order: 2),
        ],
      );
      final text = JoinCopy.dropOutConsequence(d, late);
      expect(text, startsWith('Karthik will move a backup into your slot.'));
      expect(text, contains('late dropout'));
    });

    test('the late note uses the group\'s hours, and goes when off', () {
      final threeHoursBefore = DateTime.utc(2026, 12, 12, 11, 30).toLocal();
      expect(
        JoinCopy.dropOutConsequence(
          data(me: me(), lateHours: 6),
          threeHoursBefore,
        ),
        contains("It's less than 6 hours to kickoff"),
      );
      expect(
        JoinCopy.dropOutConsequence(data(me: me(), lateHours: 0), late),
        isNot(contains('late dropout')),
      );
      expect(
        JoinCopy.dropOutConsequence(data(me: me(), lateHours: 2), early),
        isNot(contains('late dropout')),
      );
    });

    test('a backup leaving owes nothing', () {
      expect(
        JoinCopy.dropOutConsequence(data(me: me(role: 'backup')), late),
        "You'll come off the backup list.",
      );
    });

    test('after dropping out', () {
      String t(Map<String, dynamic> m) => JoinCopy.droppedOut(data(me: m));
      expect(t(me(state: 'dropped')), contains('You still owe ₹188'));
      expect(
        t(me(state: 'replaced', pay: 'not_owed')),
        "Someone took your slot, so you don't owe anything.",
      );
      expect(
        t(me(state: 'replaced', pay: 'confirmed')),
        contains('ask Karthik about a refund'),
      );
      expect(
        t(me(state: 'dropped', role: 'backup', pay: 'not_owed')),
        "You're off the backup list.",
      );
    });
  });
}
