import 'dart:math';

import 'position.dart';
import 'team_split.dart';

/// 5v5 to 11v11 (PLAN.md §4.1). Every split is checked, so the cost grows
/// fast: 22 players is ~350k splits, still well under a second.
const int maxPlayers = 22;
const int minPlayers = 2;

/// The [count] best splits, best first. Every split is tried once: player 0
/// is always on team A, so mirror images aren't counted twice. With an odd
/// number of players, team A is the bigger team.
List<TeamSplit> topSplits(List<BalancePlayer> players, {int count = 5}) {
  final n = players.length;
  if (n < minPlayers || n > maxPlayers) {
    throw ArgumentError.value(n, 'players', 'Need $minPlayers–$maxPlayers');
  }
  if (players.map((p) => p.id).toSet().length != n) {
    throw ArgumentError('Duplicate player ids');
  }
  if (count < 1) throw ArgumentError.value(count, 'count');

  final skill = [for (final p in players) p.skill];
  final total = skill.fold(0.0, (a, b) => a + b);
  // Position index per player, -1 for none.
  final pos = [for (final p in players) p.position?.index ?? -1];
  final posTotal = List.filled(Position.values.length, 0);
  for (final i in pos) {
    if (i >= 0) posTotal[i]++;
  }

  // Team A = player 0 + the players in `mask` (bits for players 1..n-1).
  // Even n: A has n/2. Odd n: A has (n-1)/2 or (n+1)/2.
  final others = n - 1;
  final sizes = n.isEven ? [n ~/ 2] : [n ~/ 2, n ~/ 2 + 1];

  final best = <(double, int)>[]; // (score, mask), sorted ascending
  final countsA = List.filled(Position.values.length, 0);

  for (final sizeA in sizes) {
    final r = sizeA - 1; // bits set besides player 0
    // Gosper's hack: every r-bit subset of `others` bits, in order.
    var mask = r == 0 ? 0 : (1 << r) - 1;
    final limit = 1 << others;
    while (mask < limit) {
      var sumA = skill[0];
      countsA.fillRange(0, countsA.length, 0);
      if (pos[0] >= 0) countsA[pos[0]]++;
      for (var i = 1; i < n; i++) {
        if (mask & (1 << (i - 1)) != 0) {
          sumA += skill[i];
          if (pos[i] >= 0) countsA[pos[i]]++;
        }
      }
      var posGap = 0;
      for (var k = 0; k < countsA.length; k++) {
        posGap += (2 * countsA[k] - posTotal[k]).abs();
      }
      final score = (2 * sumA - total).abs() + positionWeight * posGap;

      if (best.length < count || score < best.last.$1) {
        var at = best.length;
        while (at > 0 && best[at - 1].$1 > score) {
          at--;
        }
        best.insert(at, (score, mask));
        if (best.length > count) best.removeLast();
      }

      if (r == 0) break;
      final c = mask & -mask;
      final next = mask + c;
      mask = (((next ^ mask) >> 2) ~/ c) | next;
    }
  }

  return [for (final (_, mask) in best) _split(players, mask, n)];
}

TeamSplit _split(List<BalancePlayer> players, int mask, int n) {
  final a = [players[0]];
  final b = <BalancePlayer>[];
  for (var i = 1; i < n; i++) {
    (mask & (1 << (i - 1)) != 0 ? a : b).add(players[i]);
  }
  // Bigger team first when the count is odd.
  return a.length >= b.length ? TeamSplit(a, b) : TeamSplit(b, a);
}

/// Balanced teams with some variety (PLAN.md §4.5): a random pick from the
/// [topN] best splits that are within [tolerance] of the best score, so the
/// teams aren't identical every week. Sides are picked at random too.
///
/// [avoid] (the current teams, for "Reshuffle") is skipped when anything
/// else qualifies.
TeamSplit balance(
  List<BalancePlayer> players, {
  Random? random,
  int topN = 5,
  double tolerance = 1,
  TeamSplit? avoid,
}) {
  final rng = random ?? Random();
  final top = topSplits(players, count: topN + 1);
  final cutoff = top.first.score + tolerance;
  var candidates = [
    for (final s in top.take(topN))
      if (s.score <= cutoff + 1e-9) s,
  ];
  if (avoid != null) {
    final fresh = [
      for (final s in top)
        if (s.score <= cutoff + 1e-9 && !s.samePartition(avoid)) s,
    ];
    if (fresh.isNotEmpty) candidates = fresh.take(topN).toList();
  }
  final pick = candidates[rng.nextInt(candidates.length)];
  // Odd counts keep the bigger team first; even counts get random sides.
  if (pick.teamA.length == pick.teamB.length && rng.nextBool()) {
    return pick.flipped;
  }
  return pick;
}
