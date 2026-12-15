import 'package:equatable/equatable.dart';

import 'group_player.dart';
import 'results_ratings.dart';

/// A group game whose kickoff has passed (for streaks and "last played").
class PastGame extends Equatable {
  const PastGame({required this.id, required this.kickoff});

  final String id;
  final DateTime kickoff;

  @override
  List<Object?> get props => [id, kickoff];
}

/// Win rate is shown once a player has this many scored games (the same
/// threshold as results-based ratings).
const kMinGamesForWinRate = kEloMinGames;

/// A player's record in the group (organizer only, like everything in the
/// organizer app).
class PlayerStats extends Equatable {
  const PlayerStats({
    this.played = 0,
    this.wins = 0,
    this.draws = 0,
    this.losses = 0,
    this.streak = 0,
    this.lastPlayed,
  });

  /// Past games they were confirmed in and didn't drop out of.
  final int played;

  /// From games with saved teams and a score.
  final int wins;
  final int draws;
  final int losses;

  /// The group's most recent past games they played without a gap.
  final int streak;
  final DateTime? lastPlayed;

  int get scored => wins + draws + losses;

  /// 0–1, or null until [kMinGamesForWinRate] scored games.
  double? get winRate => scored < kMinGamesForWinRate ? null : wins / scored;

  @override
  List<Object?> get props => [played, wins, draws, losses, streak, lastPlayed];
}

/// Stats for every player in [players]. Wins, draws and losses come from
/// [ratedGames] (team lists, so a player listed on both sides, which is bad
/// data, is skipped, as in Elo). Streaks walk [pastGames] newest first and
/// stop at the first game the player didn't play.
Map<String, PlayerStats> playerStats({
  required List<GroupPlayer> players,
  required List<RatedGame> ratedGames,
  required List<PastGame> pastGames,
}) {
  final record = <String, List<int>>{}; // id → [w, d, l]
  for (final g in ratedGames) {
    final a = g.teamA.toSet();
    final b = g.teamB.toSet();
    final both = a.intersection(b);
    void add(Set<String> team, int scoreFor, int scoreAgainst) {
      final i = scoreFor > scoreAgainst
          ? 0
          : scoreFor == scoreAgainst
          ? 1
          : 2;
      for (final id in team.difference(both)) {
        (record[id] ??= [0, 0, 0])[i]++;
      }
    }

    add(a, g.scoreA, g.scoreB);
    add(b, g.scoreB, g.scoreA);
  }

  final newestFirst = [...pastGames]
    ..sort((x, y) => y.kickoff.compareTo(x.kickoff));

  return {
    for (final p in players)
      p.id: () {
        final r = record[p.id] ?? const [0, 0, 0];
        var streak = 0;
        for (final g in newestFirst) {
          if (!p.playedGameIds.contains(g.id)) break;
          streak++;
        }
        final last = newestFirst
            .where((g) => p.playedGameIds.contains(g.id))
            .firstOrNull;
        return PlayerStats(
          played: p.gamesPlayed,
          wins: r[0],
          draws: r[1],
          losses: r[2],
          streak: streak,
          lastPlayed: last?.kickoff,
        );
      }(),
  };
}
