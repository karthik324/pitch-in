import 'dart:math';

/// Elo ratings from game results (docs/PLAN.md §6).
///
/// Ratings are never stored: they're replayed from the full history every
/// time, so a corrected or removed score just works. Each player starts
/// from the organizer's 1–10 rating mapped onto [kEloFloor]–[kEloCeiling].

/// A 1 rating → 800, a 10 → 1200.
const kEloFloor = 800.0;
const kEloCeiling = 1200.0;

/// Points at stake per game before the margin multiplier.
const kEloK = 32.0;

/// Games a player needs before their Elo is trusted over the manual rating.
const kEloMinGames = 3;

/// 1–10 skill → Elo: 1 → 800, 5 → 977.8, 10 → 1200.
double eloFromSkill(double skill) =>
    kEloFloor + (skill - 1) * (kEloCeiling - kEloFloor) / 9;

/// Elo → the 1–10 scale (can go past either end after enough results).
double skillFromElo(double elo) =>
    1 + (elo - kEloFloor) * 9 / (kEloCeiling - kEloFloor);

/// Expected score for a team rated [a] against one rated [b] (0–1).
double expectedScore(double a, double b) => 1 / (1 + pow(10, (b - a) / 400));

/// World Football Elo margin rule: a 1-goal win (or a draw) ×1, 2 goals ×1.5,
/// 3 goals ×1.75, then +⅛ for every extra goal.
double marginMultiplier(int goalDifference) {
  final m = goalDifference.abs();
  if (m <= 1) return 1;
  if (m == 2) return 1.5;
  return 1.75 + (m - 3) / 8;
}

/// One played game with saved teams and a score. [teamA] is Blue.
class RatedGame {
  const RatedGame({
    required this.kickoff,
    required this.teamA,
    required this.teamB,
    required this.scoreA,
    required this.scoreB,
  });

  final DateTime kickoff;
  final List<String> teamA;
  final List<String> teamB;
  final int scoreA;
  final int scoreB;
}

/// A player's rating after replaying their games.
class EloRating {
  const EloRating({
    required this.rating,
    required this.games,
    required this.lastChange,
  });

  final double rating;
  final int games;

  /// Elo points gained (or lost) in their latest game.
  final double lastChange;

  /// On the 1–10 scale.
  double get skill => skillFromElo(rating);
  double get lastSkillChange => lastChange * 9 / (kEloCeiling - kEloFloor);

  /// Trusted over the manual rating once there are [kEloMinGames] games.
  bool get established => games >= kEloMinGames;

  @override
  String toString() =>
      'EloRating(${rating.toStringAsFixed(1)}, $games games, '
      '${lastChange.toStringAsFixed(1)})';
}

/// Replays [games] oldest first. [startingSkill] gives a player's 1–10
/// rating (null = unrated, counted as [unratedSkill]). Only players who
/// appear in a game get an entry.
Map<String, EloRating> replayElo(
  Iterable<RatedGame> games, {
  required double? Function(String playerId) startingSkill,
  double unratedSkill = 5,
  double k = kEloK,
}) {
  final rating = <String, double>{};
  final played = <String, int>{};
  final last = <String, double>{};

  double current(String id) => rating.putIfAbsent(
    id,
    () => eloFromSkill(startingSkill(id) ?? unratedSkill),
  );

  final sorted = [...games]..sort((a, b) => a.kickoff.compareTo(b.kickoff));
  for (final g in sorted) {
    // A player listed on both sides (bad data) would cancel out; skip them.
    final both = g.teamA.toSet().intersection(g.teamB.toSet());
    final a = [
      for (final id in g.teamA.toSet())
        if (!both.contains(id)) id,
    ];
    final b = [
      for (final id in g.teamB.toSet())
        if (!both.contains(id)) id,
    ];
    if (a.isEmpty || b.isEmpty) continue;

    double avg(List<String> t) =>
        t.map(current).reduce((x, y) => x + y) / t.length;
    final expectedA = expectedScore(avg(a), avg(b));
    final actualA = g.scoreA > g.scoreB
        ? 1.0
        : g.scoreA == g.scoreB
        ? 0.5
        : 0.0;
    final change =
        k * marginMultiplier(g.scoreA - g.scoreB) * (actualA - expectedA);

    for (final id in a) {
      rating[id] = current(id) + change;
      played[id] = (played[id] ?? 0) + 1;
      last[id] = change;
    }
    for (final id in b) {
      rating[id] = current(id) - change;
      played[id] = (played[id] ?? 0) + 1;
      last[id] = -change;
    }
  }

  return {
    for (final id in played.keys)
      id: EloRating(
        rating: rating[id]!,
        games: played[id]!,
        lastChange: last[id]!,
      ),
  };
}
