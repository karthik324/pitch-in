import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_in/features/games/domain/game.dart';
import 'package:pitch_in/features/games/domain/game_messages.dart';
import 'package:pitch_in/features/teams/data/teams_mapper.dart';
import 'package:pitch_in/features/teams/domain/reconcile.dart';
import 'package:pitch_in/features/teams/domain/teams_data.dart';
import 'package:pitch_in/features/teams/presentation/teams_copy.dart';
import 'package:team_balancer/team_balancer.dart';

import '../../helpers/teams_fakes.dart';

BalancePlayer bp(String id, double skill, [Position? pos]) =>
    BalancePlayer(id: id, skill: skill, position: pos);

void main() {
  group('reconcileTeams', () {
    const saved = SavedTeams(blue: ['a', 'b'], white: ['c', 'd']);

    test('nothing changed', () {
      final r = reconcileTeams(
        saved,
        teamsData([rp('a'), rp('b'), rp('c'), rp('d')]),
      );
      expect(r.teams, saved);
      expect(r.changes, isEmpty);
    });

    test("a backup who took the slot takes the dropout's spot", () {
      final r = reconcileTeams(
        saved,
        teamsData(
          [rp('a'), rp('c'), rp('d'), rp('e', name: 'Arjun')],
          replacements: {'b': 'e'},
          extraNames: {'b': 'Rahul'},
        ),
      );
      expect(r.teams, const SavedTeams(blue: ['a', 'e'], white: ['c', 'd']));
      expect(r.changes, ["Arjun took Rahul's place"]);
    });

    test('a dropout nobody replaced is removed', () {
      final r = reconcileTeams(
        saved,
        teamsData([rp('a'), rp('c'), rp('d')], extraNames: {'b': 'Rahul'}),
      );
      expect(r.teams, const SavedTeams(blue: ['a'], white: ['c', 'd']));
      expect(r.changes, ['Rahul dropped out']);
    });

    test('newcomers join the smaller team, Blue on a tie', () {
      final r = reconcileTeams(
        const SavedTeams(blue: ['a'], white: ['c', 'd']),
        teamsData([rp('a'), rp('c'), rp('d'), rp('x'), rp('y')]),
      );
      expect(r.teams.blue, ['a', 'x', 'y']);
      expect(r.teams.white, ['c', 'd']);
      expect(r.changes, ['x added to Blue', 'y added to Blue']);
    });

    test('a replacement already placed is not added twice', () {
      final r = reconcileTeams(
        const SavedTeams(blue: ['a', 'b'], white: ['e', 'd']),
        teamsData([rp('a'), rp('e'), rp('d')], replacements: {'b': 'e'}),
      );
      expect(r.teams, const SavedTeams(blue: ['a'], white: ['e', 'd']));
    });
  });

  group('TeamsMapper', () {
    Map<String, dynamic> part(
      String id,
      String name, {
      String role = 'confirmed',
      String state = 'active',
      String? pos = 'MID',
      Object? rating,
      int? order,
      String? replacedBy,
      String joined = '2026-12-10T10:00:00Z',
    }) => {
      'player_id': id,
      'role': role,
      'state': state,
      'position': pos,
      'joined_at': joined,
      'backup_order': order,
      'replaced_by': replacedBy,
      'player': {'name': name, 'player_ratings': rating},
    };

    test('reads players, ratings, backups, dropouts and saved teams', () {
      final d = TeamsMapper.fromRow({
        'id': 'g1',
        'turf': 'Machaxi',
        'date_time': '2026-12-12T14:30:00Z',
        'status': 'teams_made',
        'participations': [
          part('b', 'Bea', joined: '2026-12-10T11:00:00Z', rating: null),
          part('a', 'Ann', pos: 'GK', rating: {'manual_skill': 7.5}),
          part('z', 'Zed', role: 'backup', order: 2, pos: null),
          part('y', 'Yan', role: 'backup', order: 1),
          part('r', 'Rahul', state: 'replaced', replacedBy: 'b'),
          part(
            'q',
            'Quit',
            state: 'dropped',
            rating: [
              {'manual_skill': 3},
            ],
          ),
        ],
        'teams': {
          'team_a': ['a'],
          'team_b': ['b'],
        },
      });
      expect(d.status, GameStatus.teamsMade);
      expect(d.players.map((p) => p.playerId), ['a', 'b']);
      expect(d.players.first.skill, 7.5);
      expect(d.players.first.position, Position.gk);
      expect(d.players.last.skill, isNull);
      expect(d.backups, ['Yan', 'Zed']);
      expect(d.names['r'], 'Rahul');
      expect(d.replacements, {'r': 'b'});
      expect(d.saved, const SavedTeams(blue: ['a'], white: ['b']));
    });

    test('no saved teams', () {
      final d = TeamsMapper.fromRow({
        'id': 'g1',
        'turf': 't',
        'date_time': '2026-12-12T14:30:00Z',
        'status': 'open',
        'participations': [],
        'teams': null,
      });
      expect(d.saved, isNull);
      expect(d.players, isEmpty);
    });
  });

  group('TeamsCopy', () {
    test('balance labels', () {
      String label(double a, double b) =>
          TeamsCopy.balanceLabel(TeamSplit([bp('a', a)], [bp('b', b)])).$1;
      expect(label(43.5, 43), 'Very even');
      expect(label(10, 7), 'Even');
      expect(label(10, 6), 'Uneven');
      expect(
        TeamsCopy.balanceLabel(TeamSplit([bp('a', 9)], [bp('b', 2)])).$2,
        isTrue,
      );
    });

    test('positions line', () {
      final matched = TeamSplit(
        [bp('a', 5, Position.gk), bp('b', 5, Position.def)],
        [bp('c', 5, Position.gk), bp('d', 5, Position.def)],
      );
      expect(
        TeamsCopy.positions(matched),
        'Positions matched: 1 GK · 1 DEF each',
      );
      final off = TeamSplit(
        [bp('a', 5, Position.gk), bp('b', 5, Position.gk)],
        [bp('c', 5, Position.def), bp('d', 5)],
      );
      expect(
        TeamsCopy.positions(off),
        'Positions (Blue–White): GK 2–0 · DEF 0–1',
      );
      expect(
        TeamsCopy.positions(TeamSplit([bp('a', 5)], [bp('b', 5)])),
        'No positions picked',
      );
    });

    test('players are listed GK, DEF, MID, FWD, then no position', () {
      final sorted = TeamsCopy.byPosition([
        ('Arjun', Position.fwd),
        ('Manu', Position.def),
        ('Free', null),
        ('Vishnu', Position.gk),
        ('Sanjay', Position.def),
      ], (e) => e.$2);
      expect(sorted.map((e) => e.$1), [
        'Vishnu',
        'Manu',
        'Sanjay',
        'Arjun',
        'Free',
      ]);
    });

    test('unrated and totals', () {
      expect(TeamsCopy.unrated(0), isNull);
      expect(TeamsCopy.unrated(1), '1 player unrated, counted as 5');
      expect(TeamsCopy.unrated(6), '6 players unrated, counted as 5');
      expect(TeamsCopy.skill(43), '43');
      expect(TeamsCopy.skill(43.5), '43.5');
    });
  });

  test('teams message lists names and positions, never ratings', () {
    final text = GameMessages.teams(
      kickoff: DateTime(2026, 12, 12, 20),
      turf: 'Machaxi',
      blue: [('Vishnu', Position.gk), ('Karthik', null)],
      white: [('Joel', Position.gk)],
      backups: ['Nikhil', 'Faiz'],
      now: DateTime(2026, 12, 11, 9),
    );
    expect(
      text,
      '⚽ Teams · Tomorrow · 8:00 PM · Machaxi\n'
      '\n'
      '🔵 Team Blue\n'
      '• Vishnu (GK)\n'
      '• Karthik\n'
      '\n'
      '⚪ Team White\n'
      '• Joel (GK)\n'
      '\n'
      'Backups: Nikhil, Faiz',
    );
  });
}
