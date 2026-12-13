import 'dart:math';

import 'package:team_balancer/team_balancer.dart';
import 'package:test/test.dart';

BalancePlayer p(String id, double skill, [Position? pos]) =>
    BalancePlayer(id: id, skill: skill, position: pos);

Set<String> ids(List<BalancePlayer> t) => t.map((x) => x.id).toSet();

/// Every split, the slow way, to check [topSplits] against.
double bruteBest(List<BalancePlayer> ps) {
  final n = ps.length;
  var best = double.infinity;
  for (var mask = 0; mask < (1 << n); mask++) {
    final a = [
      for (var i = 0; i < n; i++)
        if (mask & (1 << i) != 0) ps[i],
    ];
    final b = [
      for (var i = 0; i < n; i++)
        if (mask & (1 << i) == 0) ps[i],
    ];
    if ((a.length - b.length).abs() > 1) continue;
    best = min(best, TeamSplit(a, b).score);
  }
  return best;
}

List<BalancePlayer> randomPlayers(Random r, int n) => [
  for (var i = 0; i < n; i++)
    p(
      'p$i',
      (r.nextInt(19) + 2) / 2, // 1.0–10.0 in halves
      r.nextInt(5) == 0 ? null : Position.values[r.nextInt(4)],
    ),
];

void main() {
  group('topSplits', () {
    test('finds the best split (checked against brute force)', () {
      final r = Random(1);
      for (var n = 2; n <= 12; n++) {
        for (var round = 0; round < 5; round++) {
          final ps = randomPlayers(r, n);
          expect(
            topSplits(ps).first.score,
            closeTo(bruteBest(ps), 1e-9),
            reason: 'n=$n round=$round',
          );
        }
      }
    });

    test('every player is on exactly one team, sizes differ by at most 1', () {
      for (final n in [2, 3, 7, 10, 15, 22]) {
        final ps = randomPlayers(Random(n), n);
        for (final s in topSplits(ps, count: 10)) {
          expect(ids(s.teamA).intersection(ids(s.teamB)), isEmpty);
          expect(ids(s.teamA).union(ids(s.teamB)), ids(ps));
          expect(s.teamA.length - s.teamB.length, inInclusiveRange(0, 1));
        }
      }
    });

    test('splits come best first and are never mirror images', () {
      final ps = [for (var i = 0; i < 10; i++) p('$i', 5)];
      final top = topSplits(ps, count: 20);
      for (var i = 1; i < top.length; i++) {
        expect(top[i].score, greaterThanOrEqualTo(top[i - 1].score));
        for (var j = 0; j < i; j++) {
          expect(top[i].samePartition(top[j]), isFalse);
        }
      }
    });

    test('evens out skill', () {
      final ps = [p('a', 10), p('b', 9), p('c', 2), p('d', 1)];
      final best = topSplits(ps).first;
      expect(best.skillGap, 0);
      expect(ids(best.teamA), anyOf({'a', 'd'}, {'b', 'c'}));
    });

    test('one goalkeeper per team beats a small skill edge', () {
      final ps = [
        p('gk1', 6, Position.gk),
        p('gk2', 6, Position.gk),
        p('a', 7, Position.mid),
        p('b', 5, Position.mid),
      ];
      final best = topSplits(ps).first;
      expect(best.countsA[Position.gk], 1);
      expect(best.countsB[Position.gk], 1);
      expect(best.positionsMatched, isTrue);
    });

    test('spreads every position evenly when skills are equal', () {
      final ps = [
        for (final pos in Position.values)
          for (var i = 0; i < 2; i++) p('${pos.code}$i', 5, pos),
      ];
      final best = topSplits(ps).first;
      expect(best.score, 0);
      for (final pos in Position.values) {
        expect(best.countsA[pos], 1);
      }
    });

    test('players without a position are ignored for positions', () {
      final ps = [p('a', 5), p('b', 5), p('c', 5, Position.gk), p('d', 5)];
      final best = topSplits(ps).first;
      expect(best.positionGap, 1); // one GK can't be split
      expect(best.skillGap, 0);
    });

    test('odd counts: the bigger team gets the weaker extra player', () {
      final ps = [p('a', 8), p('b', 8), p('c', 4), p('d', 4), p('e', 4)];
      final best = topSplits(ps).first;
      expect(best.teamA, hasLength(3));
      expect(best.teamB, hasLength(2));
      // 4+4+4 vs 8+8 is a gap of 4; 8+4+4 vs 8+4 is a gap of 4 too, but
      // anything else is worse.
      expect(best.skillGap, 4);
    });

    test('no ratings (everyone 5): balances on positions alone', () {
      final ps = [
        p('g1', 5, Position.gk),
        p('g2', 5, Position.gk),
        p('d1', 5, Position.def),
        p('d2', 5, Position.def),
        p('d3', 5, Position.def),
        p('d4', 5, Position.def),
        p('f1', 5, Position.fwd),
        p('f2', 5, Position.fwd),
      ];
      expect(topSplits(ps).first.score, 0);
    });

    test('rejects too few, too many and duplicate players', () {
      expect(() => topSplits([p('a', 5)]), throwsArgumentError);
      expect(
        () => topSplits([for (var i = 0; i < 23; i++) p('$i', 5)]),
        throwsArgumentError,
      );
      expect(() => topSplits([p('a', 5), p('a', 6)]), throwsArgumentError);
    });

    test('22 players (11v11) is fast', () {
      final ps = randomPlayers(Random(7), 22);
      final sw = Stopwatch()..start();
      final top = topSplits(ps);
      sw.stop();
      expect(top.first.teamA, hasLength(11));
      expect(sw.elapsed, lessThan(const Duration(seconds: 1)));
    });
  });

  group('balance (top-N variety)', () {
    final ps = [for (var i = 0; i < 10; i++) p('$i', (i % 5) + 3.0)];

    test('picks different teams across weeks', () {
      final r = Random(42);
      final seen = <String>{};
      for (var i = 0; i < 30; i++) {
        final s = balance(ps, random: r);
        seen.add((ids(s.teamA).toList()..sort()).join(','));
      }
      expect(seen.length, greaterThan(2));
    });

    test('never picks a split noticeably worse than the best', () {
      final best = topSplits(ps).first.score;
      final r = Random(3);
      for (var i = 0; i < 50; i++) {
        expect(balance(ps, random: r).score, lessThanOrEqualTo(best + 1));
      }
    });

    test('the same seed gives the same teams', () {
      final a = balance(ps, random: Random(9));
      final b = balance(ps, random: Random(9));
      expect(ids(a.teamA), ids(b.teamA));
    });

    test('reshuffle avoids the current teams when it can', () {
      final r = Random(5);
      var current = balance(ps, random: r);
      for (var i = 0; i < 20; i++) {
        final next = balance(ps, random: r, avoid: current);
        expect(next.samePartition(current), isFalse);
        current = next;
      }
    });

    test('reshuffle with only one good split keeps it', () {
      final two = [p('a', 10), p('b', 1)];
      final only = balance(two, random: Random(1));
      expect(
        balance(two, random: Random(2), avoid: only).samePartition(only),
        isTrue,
      );
    });

    test('odd counts keep the bigger team first', () {
      final odd = [for (var i = 0; i < 9; i++) p('$i', 5)];
      final r = Random(4);
      for (var i = 0; i < 20; i++) {
        expect(balance(odd, random: r).teamA, hasLength(5));
      }
    });
  });

  group('TeamSplit', () {
    final s = TeamSplit(
      [p('a', 8, Position.gk), p('b', 6, Position.def)],
      [p('c', 5, Position.gk), p('d', 4, Position.mid)],
    );

    test('totals, gaps and score', () {
      expect(s.skillA, 14);
      expect(s.skillB, 9);
      expect(s.skillGap, 5);
      expect(s.positionGap, 2); // DEF 1–0, MID 0–1
      expect(s.score, 5 + positionWeight * 2);
    });

    test('manual swap exchanges two players and rescores', () {
      final t = s.swap('b', 'd');
      expect(ids(t.teamA), {'a', 'd'});
      expect(ids(t.teamB), {'c', 'b'});
      expect(t.skillGap, 1); // 8+4 vs 5+6
      // Order inside a team is kept.
      expect(t.teamA.map((x) => x.id), ['a', 'd']);
    });

    test('moving one player across', () {
      final t = s.swap('b');
      expect(ids(t.teamA), {'a'});
      expect(ids(t.teamB), {'c', 'd', 'b'});
    });

    test('unknown ids are rejected', () {
      expect(() => s.swap('zz'), throwsArgumentError);
    });

    test('flipped is the same partition', () {
      expect(s.flipped.samePartition(s), isTrue);
      expect(s.flipped.teamA, s.teamB);
    });
  });
}
