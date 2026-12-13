import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_in/app/theme/app_theme.dart';
import 'package:pitch_in/core/sharing/clipboard_service.dart';
import 'package:pitch_in/core/sharing/share_service.dart';
import 'package:pitch_in/features/teams/domain/teams_data.dart';
import 'package:pitch_in/features/teams/presentation/teams_cubit.dart';
import 'package:pitch_in/features/teams/presentation/teams_page.dart';
import 'package:pitch_in/features/teams/presentation/widgets/lineup_card.dart';
import 'package:team_balancer/team_balancer.dart';

import '../../helpers/fakes.dart';
import '../../helpers/teams_fakes.dart';

const saved = SavedTeams(
  blue: ['vishnu', 'sanjay', 'karthik', 'arjun'],
  white: ['joel', 'akhil', 'deepak', 'aditya'],
);

List<RosterPlayer> roster() => [
  rp('vishnu', name: 'Vishnu', pos: Position.gk, skill: 6),
  rp('sanjay', name: 'Sanjay', pos: Position.def, skill: 6),
  rp('karthik', name: 'Karthik', pos: Position.mid, skill: 7),
  rp('arjun', name: 'Arjun', pos: Position.fwd, skill: 8),
  rp('joel', name: 'Joel', pos: Position.gk, skill: 7),
  rp('akhil', name: 'Akhil', pos: Position.def),
  rp('deepak', name: 'Deepak', pos: Position.mid, skill: 7),
  rp('aditya', name: 'Aditya', pos: Position.fwd, skill: 6),
];

late FakeShareService share;
late FakeClipboardService clipboard;

Future<FakeTeamsRepository> pumpTeams(
  WidgetTester tester, {
  TeamsData? data,
}) async {
  tester.view.physicalSize = const Size(390, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  share = FakeShareService();
  clipboard = FakeClipboardService();
  final repo = FakeTeamsRepository(
    data ?? teamsData(roster(), saved: saved, backups: ['Nikhil']),
  );
  await tester.pumpWidget(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider<ShareService>.value(value: share),
        RepositoryProvider<ClipboardService>.value(value: clipboard),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: BlocProvider(
          create: (_) => TeamsCubit(
            gameId: 'g1',
            repository: repo,
            balancer: (p, avoid) async =>
                balance(p, avoid: avoid, random: Random(1)),
          )..load(),
          child: const TeamsPage(gameId: 'g1'),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

void main() {
  testWidgets('shows both teams and the balance, like the mockup', (
    tester,
  ) async {
    await pumpTeams(tester);
    expect(find.text('Balanced teams'), findsOneWidget);
    expect(
      find.text('8 players · ratings visible only to you'),
      findsOneWidget,
    );
    expect(find.text('Team Blue'), findsOneWidget);
    expect(find.text('Team White'), findsOneWidget);
    expect(find.text('Skill balance'), findsOneWidget);
    // Blue 6+6+7+8 = 27, White 7+5+7+6 = 25 (Akhil unrated → 5).
    expect(find.text('27'), findsOneWidget);
    expect(find.text('25'), findsOneWidget);
    expect(find.text('Even'), findsOneWidget);
    expect(
      find.text('Positions matched: 1 GK · 1 DEF · 1 MID · 1 FWD each'),
      findsOneWidget,
    );
    expect(find.text('1 player unrated, counted as 5'), findsOneWidget);
    expect(find.text('Rate players'), findsOneWidget);
    expect(find.text('Tap two players to swap them by hand'), findsOneWidget);
    expect(find.text('Reshuffle'), findsOneWidget);
    expect(find.text('Share lineup'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tap two players to swap them; it saves', (tester) async {
    final repo = await pumpTeams(tester);
    await tester.tap(find.text('Arjun'));
    await tester.pump();
    expect(find.text('Now tap a player in the other team'), findsOneWidget);
    await tester.tap(find.text('Aditya'));
    await tester.pumpAndSettle();
    expect(repo.saves.last.blue, ['vishnu', 'sanjay', 'karthik', 'aditya']);
    expect(find.text('Tap two players to swap them by hand'), findsOneWidget);
  });

  testWidgets('player rows are big enough to tap and labelled', (tester) async {
    await pumpTeams(tester);
    final row = tester.getSize(
      find.ancestor(of: find.text('Arjun'), matching: find.byType(InkWell)),
    );
    expect(row.height, greaterThanOrEqualTo(44));
    final handle = tester.ensureSemantics();
    expect(find.bySemanticsLabel('Arjun, FWD'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('reshuffle makes new teams', (tester) async {
    final repo = await pumpTeams(tester);
    await tester.tap(find.text('Reshuffle'));
    await tester.pumpAndSettle();
    expect(repo.saves, isNotEmpty);
    final s = repo.saves.last;
    expect({...s.blue, ...s.white}, hasLength(8));
    expect(s.blue.toSet(), isNot(saved.blue.toSet()));
  });

  testWidgets('players changed: notice with Rebalance', (tester) async {
    final repo = await pumpTeams(tester);
    repo.data = teamsData(
      [
        for (final p in roster())
          if (p.playerId != 'karthik') p,
        rp('nikhil', name: 'Nikhil', pos: Position.mid),
      ],
      saved: saved,
      replacements: {'karthik': 'nikhil'},
      extraNames: {'karthik': 'Karthik'},
    );
    repo.pushChange();
    await tester.pumpAndSettle();
    expect(
      find.text('Players changed since the teams were made'),
      findsOneWidget,
    );
    expect(find.text("• Nikhil took Karthik's place"), findsOneWidget);
    await tester.tap(find.text('Rebalance'));
    await tester.pumpAndSettle();
    expect(
      find.text('Players changed since the teams were made'),
      findsNothing,
    );
  });

  testWidgets('too few players', (tester) async {
    await pumpTeams(tester, data: teamsData([rp('a'), rp('b')]));
    expect(
      find.text('Teams need at least 4 players. 2 are in so far.'),
      findsOneWidget,
    );
    expect(find.text('Reshuffle'), findsNothing);
  });

  testWidgets('Share lineup previews the card; share and copy', (tester) async {
    await pumpTeams(tester);
    await tester.tap(find.text('Share lineup'));
    await tester.pumpAndSettle();

    expect(find.byType(LineupCard), findsOneWidget);
    expect(find.text('SATURDAY LINEUP'), findsOneWidget);
    expect(find.text('Blue vs White'), findsOneWidget);
    expect(find.text('8:00 PM · Machaxi'), findsOneWidget);
    expect(find.text('Backups: Nikhil'), findsOneWidget);
    expect(find.text('Made with Pitch In'), findsOneWidget);
    // Names and positions only: no rating totals on the card.
    expect(
      find.descendant(of: find.byType(LineupCard), matching: find.text('27')),
      findsNothing,
    );

    await tester.tap(find.text('Copy as text'));
    await tester.pump();
    expect(clipboard.copied.single, contains('🔵 Team Blue\n• Vishnu (GK)'));
    expect(find.text('Teams copied'), findsOneWidget);

    await tester.runAsync(() async {
      await tester.tap(find.text('Share image'));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.pumpAndSettle();
    expect(share.images, ['pitch-in-lineup.png']);
  });

  testWidgets('the lineup card fits 11 a side', (tester) async {
    final names = [for (var i = 0; i < 11; i++) ('Siddharth $i', Position.mid)];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Center(
          child: LineupCard(
            data: LineupData(
              kickoff: DateTime(2026, 12, 12, 20),
              turf: 'Machaxi',
              blue: names,
              white: names,
              backups: ['A', 'B', 'C'],
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
