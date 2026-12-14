import 'package:team_balancer/team_balancer.dart';
import 'package:test/test.dart';

RatedGame game(
  int day,
  List<String> a,
  List<String> b,
  int scoreA,
  int scoreB,
) => RatedGame(
  kickoff: DateTime(2026, 12, day),
  teamA: a,
  teamB: b,
  scoreA: scoreA,
  scoreB: scoreB,
);

void main() {
  group('scale', () {
    test('1–10 maps onto 800–1200 and back', () {
      expect(eloFromSkill(1), 800);
      expect(eloFromSkill(10), 1200);
      expect(eloFromSkill(5), closeTo(977.8, 0.1));
      for (final s in [1.0, 3.5, 7.0, 10.0]) {
        expect(skillFromElo(eloFromSkill(s)), closeTo(s, 1e-9));
      }
    });

    test('expected score', () {
      expect(expectedScore(1000, 1000), 0.5);
      expect(expectedScore(1400, 1000), closeTo(10 / 11, 1e-9));
      expect(expectedScore(1000, 1400), closeTo(1 / 11, 1e-9));
    });

    test('margin multiplier', () {
      expect(marginMultiplier(0), 1);
      expect(marginMultiplier(1), 1);
      expect(marginMultiplier(-2), 1.5);
      expect(marginMultiplier(3), 1.75);
      expect(marginMultiplier(5), 2);
    });
  });

  group('replayElo', () {
    double? five(String _) => 5;

    test('equal teams: the winners gain K/2, the losers lose it', () {
      final r = replayElo([
        game(1, ['a', 'b'], ['c', 'd'], 2, 1),
      ], startingSkill: five);
      final start = eloFromSkill(5);
      expect(r['a']!.rating, closeTo(start + 16, 1e-9));
      expect(r['b']!.rating, closeTo(start + 16, 1e-9));
      expect(r['c']!.rating, closeTo(start - 16, 1e-9));
      expect(r['a']!.lastChange, closeTo(16, 1e-9));
      expect(r['c']!.lastChange, closeTo(-16, 1e-9));
      expect(r['a']!.games, 1);
    });

    test('a draw between equal teams changes nothing', () {
      final r = replayElo([
        game(1, ['a'], ['b'], 3, 3),
      ], startingSkill: five);
      expect(r['a']!.rating, eloFromSkill(5));
      expect(r['b']!.rating, eloFromSkill(5));
    });

    test('a draw moves the weaker team up', () {
      final r = replayElo([
        game(1, ['strong'], ['weak'], 1, 1),
      ], startingSkill: (id) => id == 'strong' ? 9 : 3);
      expect(r['weak']!.lastChange, greaterThan(0));
      expect(r['strong']!.lastChange, lessThan(0));
    });

    test('a big win moves ratings more', () {
      double gain(int a, int b) => replayElo([
        game(1, ['a'], ['b'], a, b),
      ], startingSkill: five)['a']!.lastChange;
      expect(gain(5, 0), closeTo(gain(1, 0) * 2, 1e-9));
      expect(gain(2, 0), closeTo(gain(1, 0) * 1.5, 1e-9));
    });

    test('ratings are zero-sum per game', () {
      final r = replayElo([
        game(1, ['a', 'b', 'c'], ['d', 'e'], 4, 2),
      ], startingSkill: (id) => {'a': 8.0, 'b': 4.0, 'd': 6.0}[id]);
      final teamA = ['a', 'b', 'c'].map((id) => r[id]!.lastChange);
      final teamB = ['d', 'e'].map((id) => r[id]!.lastChange);
      expect(teamA.toSet(), hasLength(1));
      expect(teamA.first, closeTo(-teamB.first, 1e-9));
    });

    test('team strength is the average, unrated players count as 5', () {
      // Average 6 vs average 6: an even game.
      final r = replayElo([
        game(1, ['x', 'y'], ['u', 'v'], 1, 0),
      ], startingSkill: (id) => {'x': 7.0, 'u': 7.0}[id]);
      expect(r['x']!.lastChange, closeTo(16, 1e-9));
    });

    test('games are replayed oldest first, whatever the input order', () {
      final games = [
        game(8, ['a'], ['b'], 0, 1),
        game(1, ['a'], ['b'], 3, 0),
      ];
      final r1 = replayElo(games, startingSkill: five);
      final r2 = replayElo(games.reversed, startingSkill: five);
      expect(r1['a']!.rating, r2['a']!.rating);
      // The latest game (a lost) is the last change.
      expect(r1['a']!.lastChange, lessThan(0));
      expect(r1['a']!.games, 2);
    });

    test('established after three games', () {
      final r = replayElo([
        game(1, ['a'], ['b'], 1, 0),
        game(2, ['a'], ['c'], 1, 0),
        game(3, ['a'], ['b'], 1, 0),
      ], startingSkill: five);
      expect(r['a']!.established, isTrue);
      expect(r['b']!.established, isFalse);
      expect(r['c']!.games, 1);
      expect(r['a']!.skill, greaterThan(5));
    });

    test('players not in any game get no entry; empty sides are skipped', () {
      final r = replayElo([
        game(1, ['a'], [], 1, 0),
      ], startingSkill: five);
      expect(r, isEmpty);
    });

    test('someone listed on both teams is left out of that game', () {
      final r = replayElo([
        game(1, ['a', 'x'], ['b', 'x'], 1, 0),
      ], startingSkill: five);
      expect(r.containsKey('x'), isFalse);
      expect(r['a']!.lastChange, closeTo(16, 1e-9));
    });
  });
}
