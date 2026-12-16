import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_in/app/theme/app_theme.dart';
import 'package:pitch_in/core/sharing/link_launcher.dart';
import 'package:pitch_in/features/players/domain/player_stats.dart';
import 'package:pitch_in/features/players/domain/results_ratings.dart';
import 'package:pitch_in/features/players/presentation/players_cubit.dart';
import 'package:pitch_in/features/players/presentation/widgets/player_sheets.dart';

import '../../helpers/fakes.dart';
import '../../helpers/players_fakes.dart';

RatedGame rg(int day, List<String> a, List<String> b, int sa, int sb) =>
    RatedGame(
      kickoff: DateTime.utc(2026, 11, day, 14),
      teamA: a,
      teamB: b,
      scoreA: sa,
      scoreB: sb,
    );

PastGame past(int day) =>
    PastGame(id: 'g$day', kickoff: DateTime.utc(2026, 11, day, 14));

void main() {
  group('playerStats', () {
    test('wins, draws and losses for either team', () {
      final s = playerStats(
        players: [gp('A'), gp('B')],
        ratedGames: [
          rg(1, ['a'], ['b'], 3, 1), // a wins as Blue
          rg(8, ['b'], ['a'], 0, 2), // a wins as White
          rg(15, ['a'], ['b'], 2, 2), // draw
          rg(22, ['b'], ['a'], 4, 0), // a loses as White
        ],
        pastGames: const [],
      );
      expect((s['a']!.wins, s['a']!.draws, s['a']!.losses), (2, 1, 1));
      expect((s['b']!.wins, s['b']!.draws, s['b']!.losses), (1, 1, 2));
      expect(s['a']!.winRate, 0.5);
    });

    test('a player listed on both teams is skipped, as in Elo', () {
      final s = playerStats(
        players: [gp('A'), gp('B')],
        ratedGames: [
          rg(1, ['a', 'b'], ['b'], 1, 0),
        ],
        pastGames: const [],
      );
      expect(s['a']!.wins, 1);
      expect(s['b']!.scored, 0);
    });

    test('win rate only from $kMinGamesForWinRate scored games', () {
      PlayerStats after(int n) => playerStats(
        players: [gp('A')],
        ratedGames: [
          for (var i = 0; i < n; i++) rg(i + 1, ['a'], ['x'], 1, 0),
        ],
        pastGames: const [],
      )['a']!;
      expect(after(2).winRate, isNull);
      expect(after(3).winRate, 1);
    });

    test('streak counts back from the latest game until a miss', () {
      final games = [past(1), past(8), past(15), past(22)];
      final s = playerStats(
        players: [
          gp('A', played: {'g8', 'g15', 'g22'}),
          gp('B', played: {'g1', 'g8', 'g15'}), // missed the latest
          gp('C', played: {'g1', 'g15', 'g22'}), // gap at g8
        ],
        ratedGames: const [],
        // Order doesn't matter.
        pastGames: games.reversed.toList(),
      );
      expect(s['a']!.streak, 3);
      expect(s['b']!.streak, 0);
      expect(s['c']!.streak, 2);
      expect(s['b']!.lastPlayed, DateTime.utc(2026, 11, 15, 14));
      expect(s['a']!.played, 3);
    });

    test('nothing played yet', () {
      final s = playerStats(
        players: [gp('A')],
        ratedGames: const [],
        pastGames: [past(1)],
      )['a']!;
      expect(s, const PlayerStats());
      expect(s.winRate, isNull);
      expect(s.lastPlayed, isNull);
    });
  });

  group('Sheet text', () {
    test('record, win rate and footnote', () {
      final s = PlayerStats(
        played: 18,
        wins: 9,
        draws: 3,
        losses: 6,
        streak: 4,
        lastPlayed: DateTime(2026, 12, 12, 20),
      );
      expect(PlayerStatsSection.record(s), '9 · 3 · 6');
      expect(PlayerStatsSection.winRate(s), '50%');
      expect(PlayerStatsSection.footnote(s), 'Last played Sat 12 Dec.');

      final early = PlayerStats(
        played: 2,
        wins: 1,
        losses: 1,
        lastPlayed: DateTime(2026, 12, 12, 20),
      );
      expect(PlayerStatsSection.winRate(early), '–');
      expect(
        PlayerStatsSection.footnote(early),
        'Last played Sat 12 Dec. Win rate after 3 scored games.',
      );
      expect(
        PlayerStatsSection.footnote(const PlayerStats()),
        'Hasn’t played yet.',
      );
    });
  });

  group('Players tab', () {
    FakePlayersRepository repo() =>
        FakePlayersRepository([
            gp('Arjun', played: {'g1', 'g8', 'g15'}),
            gp('Joel', played: {'g8'}),
          ])
          ..pastGames = [past(1), past(8), past(15)]
          ..ratedGames = [
            rg(1, ['arjun'], ['x'], 2, 0),
            rg(8, ['arjun'], ['joel'], 1, 1),
            rg(15, ['x'], ['arjun'], 0, 3),
          ];

    test('stats load with the players', () async {
      final cubit = PlayersCubit(
        groups: FakeGroupRepository(),
        players: repo(),
      );
      await cubit.load();
      final arjun = cubit.state.stats['arjun']!;
      expect((arjun.wins, arjun.draws, arjun.losses), (2, 1, 0));
      expect(arjun.streak, 3);
      expect(cubit.state.stats['joel']!.streak, 0);

      // A rating change keeps the stats.
      await cubit.rate('joel', 6);
      expect(cubit.state.stats['arjun'], arjun);
      await cubit.close();
    });

    testWidgets('the player sheet shows them', (tester) async {
      final cubit = PlayersCubit(
        groups: FakeGroupRepository(),
        players: repo(),
      );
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
                    onPressed: () => showPlayerSheet(context, 'arjun'),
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
      expect(find.text('Stats'), findsOneWidget);
      expect(find.text('2 · 1 · 0'), findsOneWidget);
      expect(find.text('67%'), findsOneWidget);
      expect(find.bySemanticsLabel('3 in a row'), findsOneWidget);
      expect(find.textContaining('Last played'), findsOneWidget);
      await cubit.close();
    });
  });
}
