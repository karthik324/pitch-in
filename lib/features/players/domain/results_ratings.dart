import 'package:team_balancer/team_balancer.dart';

export 'package:team_balancer/team_balancer.dart'
    show EloRating, RatedGame, kEloMinGames;

/// Results-based ratings (PLAN.md §6) for a group: every game with saved
/// teams and a score, replayed from the organizer's 1–10 ratings.
///
/// [manual] is player id → 1–10 rating (unrated players are left out and
/// start at 5). With [before], only games that kicked off earlier count, so
/// a game's own result never feeds into its teams.
Map<String, EloRating> resultsRatings(
  Iterable<RatedGame> games, {
  required Map<String, double> manual,
  DateTime? before,
}) => replayElo(
  before == null ? games : games.where((g) => g.kickoff.isBefore(before)),
  startingSkill: (id) => manual[id],
);

/// The skill the balancer uses: results-based once a player has
/// [kEloMinGames] games, otherwise the manual rating (null if unrated).
double? balanceSkill({double? manual, EloRating? elo}) =>
    elo != null && elo.established ? elo.skill : manual;
