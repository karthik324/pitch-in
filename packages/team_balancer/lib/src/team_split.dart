import 'position.dart';

/// A player as the balancer sees them. [skill] is the organizer's private
/// rating (1–10; unrated players are passed in as 5). Players without a
/// [position] don't count towards the position balance.
class BalancePlayer {
  const BalancePlayer({required this.id, required this.skill, this.position});

  final String id;
  final double skill;
  final Position? position;

  @override
  String toString() => 'BalancePlayer($id, $skill, ${position?.code})';
}

/// How much one unit of position imbalance costs, in skill points
/// (PLAN.md §5). One extra defender on one side and one fewer on the other
/// is a gap of 2, so it costs as much as 4 skill points.
const double positionWeight = 2;

/// One way of splitting the players into two teams, with its balance.
class TeamSplit {
  TeamSplit(List<BalancePlayer> teamA, List<BalancePlayer> teamB)
    : teamA = List.unmodifiable(teamA),
      teamB = List.unmodifiable(teamB);

  final List<BalancePlayer> teamA;
  final List<BalancePlayer> teamB;

  late final double skillA = _sum(teamA);
  late final double skillB = _sum(teamB);
  double get skillGap => (skillA - skillB).abs();

  late final Map<Position, int> countsA = _counts(teamA);
  late final Map<Position, int> countsB = _counts(teamB);

  /// Sum over GK/DEF/MID/FWD of the difference in head count.
  int get positionGap =>
      Position.values.fold(0, (s, p) => s + (countsA[p]! - countsB[p]!).abs());

  bool get positionsMatched => positionGap == 0;

  /// Lower is better.
  double get score => skillGap + positionWeight * positionGap;

  /// Blue ↔ White, same teams.
  TeamSplit get flipped => TeamSplit(teamB, teamA);

  /// Swaps two players, one from each team (manual swap on the Teams
  /// screen), or moves one across when [b] is null.
  TeamSplit swap(String a, [String? b]) {
    BalancePlayer? find(String id) =>
        [...teamA, ...teamB].where((p) => p.id == id).firstOrNull;
    final pa = find(a);
    final pb = b == null ? null : find(b);
    if (pa == null || (b != null && pb == null)) {
      throw ArgumentError('Unknown player');
    }
    List<BalancePlayer> move(List<BalancePlayer> team) => [
      for (final p in team)
        if (p.id == pa.id) ?pb else if (p.id == pb?.id) pa else p,
      if (pb == null && !team.contains(pa)) pa,
    ];
    return TeamSplit(move(teamA), move(teamB));
  }

  /// The same two groups of players, whichever side each is on.
  bool samePartition(TeamSplit other) {
    final a = teamA.map((p) => p.id).toSet();
    final oa = other.teamA.map((p) => p.id).toSet();
    final ob = other.teamB.map((p) => p.id).toSet();
    bool eq(Set<String> x, Set<String> y) =>
        x.length == y.length && x.containsAll(y);
    return eq(a, oa) || eq(a, ob);
  }

  static double _sum(List<BalancePlayer> t) =>
      t.fold(0.0, (s, p) => s + p.skill);

  static Map<Position, int> _counts(List<BalancePlayer> t) => {
    for (final pos in Position.values)
      pos: t.where((p) => p.position == pos).length,
  };

  @override
  String toString() =>
      'TeamSplit(A: ${teamA.map((p) => p.id)}, B: ${teamB.map((p) => p.id)}, '
      'score: $score)';
}
