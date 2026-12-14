import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_in/app/theme/app_theme.dart';
import 'package:pitch_in/core/sharing/link_launcher.dart';
import 'package:pitch_in/features/games/data/game_mapper.dart';
import 'package:pitch_in/features/games/presentation/details/game_details_cubit.dart';
import 'package:pitch_in/features/players/data/rated_games_query.dart';
import 'package:pitch_in/features/players/domain/results_ratings.dart';
import 'package:pitch_in/features/players/presentation/players_cubit.dart';
import 'package:pitch_in/features/players/presentation/widgets/player_sheets.dart';
import 'package:pitch_in/features/teams/data/teams_mapper.dart';
import 'package:pitch_in/features/teams/presentation/teams_copy.dart';

import '../../helpers/fakes.dart';
import '../../helpers/game_builders.dart';
import '../../helpers/players_fakes.dart';

RatedGame rg(int day, List<String> a, List<String> b, int sa, int sb) =>
    RatedGame(
      kickoff: DateTime.utc(2026, 11, day, 14),
      teamA: a,
      teamB: b,
      scoreA: sa,
      scoreB: sb,
    );

void main() {
  group('RatedGamesQuery mapping', () {
    test('games with teams and a result', () {
      final games = RatedGamesQuery.fromRows([
        {
          'date_time': '2026-11-29T14:30:00Z',
          'teams': {
            'team_a': ['a', 'b'],
            'team_b': ['c', 'd'],
          },
          'results': {'score_a': 4, 'score_b': 2},
        },
        // Older PostgREST: one-element lists.
        {
          'date_time': '2026-12-06T14:30:00Z',
          'teams': [
            {
              'team_a': ['a'],
              'team_b': ['c'],
            },
          ],
          'results': [
            {'score_a': 0, 'score_b': 0},
          ],
        },
        // Missing either half: skipped.
        {'date_time': '2026-12-07T14:30:00Z', 'teams': null, 'results': null},
      ]);
      expect(games, hasLength(2));
      expect(games.first.teamA, ['a', 'b']);
      expect(games.first.scoreA, 4);
      expect(games.first.kickoff, DateTime.utc(2026, 11, 29, 14, 30));
      expect(games.last.scoreB, 0);
    });

    test('manual ratings: only rated players', () {
      final m = RatedGamesQuery.manualFromRows([
        {
          'id': 'a',
          'player_ratings': {'manual_skill': 7},
        },
        {
          'id': 'b',
          'player_ratings': [
            {'manual_skill': 6.5},
          ],
        },
        {'id': 'c', 'player_ratings': null},
        {
          'id': 'd',
          'player_ratings': {'manual_skill': null},
        },
      ]);
      expect(m, {'a': 7.0, 'b': 6.5});
    });
  });

  group('resultsRatings', () {
    test('only games before the given kickoff count', () {
      final games = [
        rg(1, ['a'], ['b'], 1, 0),
        rg(8, ['a'], ['b'], 1, 0),
      ];
      final all = resultsRatings(games, manual: const {});
      final early = resultsRatings(
        games,
        manual: const {},
        before: DateTime.utc(2026, 11, 8, 14),
      );
      expect(all['a']!.games, 2);
      expect(early['a']!.games, 1);
    });

    test('starts from the manual rating', () {
      final r = resultsRatings(
        [
          rg(1, ['a'], ['b'], 1, 1),
        ],
        manual: {'a': 9, 'b': 3},
      );
      expect(r['a']!.skill, lessThan(9));
      expect(r['a']!.skill, greaterThan(8.5));
    });

    test('balance skill: results-based only once established', () {
      const two = EloRating(rating: 1100, games: 2, lastChange: 10);
      const three = EloRating(rating: 1100, games: 3, lastChange: 10);
      expect(balanceSkill(manual: 6, elo: two), 6);
      expect(balanceSkill(manual: null, elo: two), isNull);
      expect(balanceSkill(manual: 6, elo: three), closeTo(7.75, 1e-9));
      expect(balanceSkill(manual: null, elo: three), closeTo(7.75, 1e-9));
      expect(balanceSkill(manual: 6), 6);
    });
  });

  group('Teams', () {
    Map<String, dynamic> row() => {
      'id': 'g1',
      'turf': 'Machaxi',
      'date_time': '2026-12-12T14:30:00Z',
      'status': 'open',
      'participations': [
        for (final (id, skill) in [('a', 7), ('b', null), ('c', 4)])
          {
            'player_id': id,
            'role': 'confirmed',
            'state': 'active',
            'position': 'MID',
            'joined_at': '2026-12-10T10:00:00Z',
            'player': {
              'name': id.toUpperCase(),
              'player_ratings': skill == null ? null : {'manual_skill': skill},
            },
          },
      ],
      'teams': null,
    };

    test('established players are balanced on their results', () {
      final d = TeamsMapper.fromRow(
        row(),
        elo: {
          'a': const EloRating(rating: 1000, games: 5, lastChange: 0),
          'b': const EloRating(rating: 1200, games: 4, lastChange: 0),
          'c': const EloRating(rating: 1200, games: 1, lastChange: 0),
        },
      );
      final skill = {for (final p in d.players) p.playerId: p.skill};
      expect(skill['a'], closeTo(5.5, 1e-9)); // results, not the manual 7
      expect(skill['b'], 10); // unrated, but has results
      expect(skill['c'], 4); // one game: still the manual rating
    });

    test('totals show one decimal at most', () {
      expect(TeamsCopy.skill(43.27), '43.3');
      expect(TeamsCopy.skill(43.04), '43');
      expect(TeamsCopy.skill(43.5), '43.5');
    });
  });

  group('Players', () {
    test('results-based ratings load and follow rating changes', () async {
      final repo =
          FakePlayersRepository([gp('Arjun', rating: 8), gp('Joel', rating: 4)])
            ..ratedGames = [
              rg(1, ['arjun'], ['joel'], 2, 2),
            ];
      final cubit = PlayersCubit(groups: FakeGroupRepository(), players: repo);
      await cubit.load();
      final ids = {for (final p in cubit.state.players) p.name: p.id};
      final before = cubit.state.elo[ids['Joel']]!;
      expect(before.games, 1);
      expect(before.lastChange, greaterThan(0)); // the weaker side drew

      await cubit.rate(ids['Joel']!, 8);
      final after = cubit.state.elo[ids['Joel']]!;
      expect(after.lastChange, closeTo(0, 1e-9)); // now an even draw
      await cubit.close();
    });

    test('the sheet note', () {
      const e = EloRating(rating: 1100, games: 5, lastChange: 16);
      expect(ResultsRatingNote.line(e), 'From results: 7.8 · ▲0.4 last game');
      expect(
        ResultsRatingNote.note(e),
        '5 games. Teams use this instead of your rating.',
      );
      const n = EloRating(rating: 960, games: 1, lastChange: -17.8);
      expect(ResultsRatingNote.line(n), 'From results: 4.6 · ▼0.4 last game');
      expect(
        ResultsRatingNote.note(n),
        '1 game. Teams use it after 3; until then, your rating.',
      );
    });

    testWidgets('the player sheet shows it', (tester) async {
      final repo =
          FakePlayersRepository([gp('Arjun', rating: 8), gp('Joel', rating: 4)])
            ..ratedGames = [
              rg(1, ['arjun'], ['joel'], 0, 3),
            ];
      final cubit = PlayersCubit(groups: FakeGroupRepository(), players: repo);
      await cubit.load();
      await tester.pumpWidget(
        RepositoryProvider<LinkLauncher>.value(
          value: FakeLinkLauncher(),
          child: MaterialApp(
            theme: AppTheme.light(),
            home: BlocProvider.value(
              value: cubit,
              child: Builder(
                builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () => showPlayerSheet(
                      context,
                      cubit.state.players
                          .firstWhere((p) => p.name == 'Joel')
                          .id,
                    ),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.textContaining('From results: '), findsOneWidget);
      expect(find.textContaining('▲'), findsOneWidget);
      await cubit.close();
    });
  });

  group('Game details', () {
    test('teams flag from the row', () {
      Map<String, dynamic> row(Object? teams) => {
        'id': 'g1',
        'turf': 't',
        'date_time': '2026-12-12T14:30:00Z',
        'total_cost': 2800,
        'slots': 14,
        'share_per_person': 200,
        'status': 'played',
        'teams': teams,
      };
      expect(GameMapper.fromRow(row({'game_id': 'g1'})).hasTeams, isTrue);
      expect(GameMapper.fromRow(row(null)).hasTeams, isFalse);
      expect(GameMapper.fromRow(row([])).hasTeams, isFalse);
    });

    test('the result can be entered from kickoff on', () async {
      final kickoff = DateTime(2026, 12, 12, 20);
      var now = DateTime(2026, 12, 12, 19, 59);
      final cubit = GameDetailsCubit(
        gameId: 'g1',
        repository: FakeGameDetailsRepository(game(at: kickoff)),
        clipboard: FakeClipboardService(),
        clock: () => now,
      );
      await cubit.load();
      expect(cubit.canEnterResult, isFalse);
      now = kickoff;
      expect(cubit.canEnterResult, isTrue);
      await cubit.close();
    });
  });
}
