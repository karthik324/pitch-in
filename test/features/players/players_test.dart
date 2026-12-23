import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_in/app/theme/app_theme.dart';
import 'package:pitch_in/core/sharing/link_launcher.dart';
import 'package:pitch_in/core/widgets/labeled_text_field.dart';
import 'package:pitch_in/features/games/domain/game.dart';
import 'package:pitch_in/features/players/data/players_mapper.dart';
import 'package:pitch_in/features/players/domain/group_player.dart';
import 'package:pitch_in/features/players/domain/players_repository.dart';
import 'package:pitch_in/features/players/presentation/players_cubit.dart';
import 'package:pitch_in/features/players/presentation/players_page.dart';

import '../../helpers/fakes.dart';
import '../../helpers/players_fakes.dart';

List<GroupPlayer> squad() => [
  gp('Arjun', pos: Position.fwd, rating: 8, games: 18, phone: '+919000000001'),
  gp('Joel', pos: Position.gk, rating: 7, games: 20),
  gp('Kiran', pos: Position.mid, games: 9),
  gp('Karthik', pos: Position.mid, rating: 7, games: 22, organizer: true),
  gp('Abe', pos: Position.def),
];

void main() {
  group('sortPlayers', () {
    test('unrated first, then highest rating, names alphabetically', () {
      expect(sortPlayers(squad()).map((p) => p.name), [
        'Abe',
        'Kiran',
        'Arjun',
        'Joel',
        'Karthik',
      ]);
    });
  });

  group('PlayersMapper', () {
    final now = DateTime.utc(2026, 12, 13);
    Map<String, dynamic> part(String role, String state, String at) => {
      'game_id': 'g-$at',
      'role': role,
      'state': state,
      'game': {'date_time': at},
    };

    test('counts past games played; reads rating and organizer', () {
      final p = PlayersMapper.fromRow({
        'id': 'p1',
        'name': 'Arjun',
        'phone': '+919000000001',
        'preferred_position': 'FWD',
        'user_id': 'u1',
        'player_ratings': {'manual_skill': 7.5},
        'participations': [
          part('confirmed', 'active', '2026-12-06T14:30:00Z'), // played
          part('confirmed', 'active', '2026-12-12T14:30:00Z'), // played
          part('confirmed', 'active', '2026-12-20T14:30:00Z'), // upcoming
          part('confirmed', 'dropped', '2026-11-29T14:30:00Z'), // dropped
          part('backup', 'active', '2026-11-22T14:30:00Z'), // didn't play
        ],
      }, now: now);
      expect(p.gamesPlayed, 2);
      expect(p.playedGameIds, {
        'g-2026-12-06T14:30:00Z',
        'g-2026-12-12T14:30:00Z',
      });
      expect(p.rating, 8); // 7.5 rounds to a whole number
      expect(p.position, Position.fwd);
      expect(p.isOrganizer, isTrue);
      expect(p.hasHistory, isTrue);
      expect(p.removed, isFalse);
    });

    test('removed, with only a dropout as history', () {
      final p = PlayersMapper.fromRow({
        'id': 'p3',
        'name': 'Vik',
        'user_id': null,
        'removed_at': '2026-12-20T10:00:00Z',
        'participations': [
          part('confirmed', 'dropped', '2026-11-29T14:30:00Z'),
        ],
      }, now: now);
      expect(p.removed, isTrue);
      expect(p.hasHistory, isTrue);
      expect(p.gamesPlayed, 0);
    });

    test('unrated, no position, no games', () {
      final p = PlayersMapper.fromRow({
        'id': 'p2',
        'name': 'Abe',
        'phone': null,
        'preferred_position': null,
        'user_id': null,
        'player_ratings': null,
        'participations': [],
      }, now: now);
      expect(p.rating, isNull);
      expect(p.position, isNull);
      expect(p.gamesPlayed, 0);
      expect(p.isOrganizer, isFalse);
      expect(p.hasHistory, isFalse);
      expect(p.removed, isFalse);
    });
  });

  group('PlayersCubit', () {
    late FakePlayersRepository repo;
    PlayersCubit cubit() =>
        PlayersCubit(groups: FakeGroupRepository(), players: repo);

    setUp(() => repo = FakePlayersRepository(squad()));

    test('loads the group and sorted players; filter by position', () async {
      final c = cubit();
      await c.load();
      expect(c.state.status, PlayersStatus.ready);
      expect(c.state.group, isNotNull);
      expect(c.state.players.first.name, 'Abe');
      c.filterBy(Position.mid);
      expect(c.state.visible.map((p) => p.name), ['Kiran', 'Karthik']);
      c.filterBy(null);
      expect(c.state.visible, hasLength(5));
    });

    test('a failed first load shows retry', () async {
      repo.failFetch = true;
      final c = cubit();
      await c.load();
      expect(c.state.status, PlayersStatus.failed);
      repo.failFetch = false;
      await c.load();
      expect(c.state.status, PlayersStatus.ready);
    });

    test('rating saves at once; list re-sorts only on resort', () async {
      final c = cubit();
      await c.load();
      await c.rate('abe', 9);
      expect(repo.ratings, [('abe', 9)]);
      expect(c.state.player('abe')!.rating, 9);
      expect(c.state.players.first.name, 'Abe'); // not jumped yet
      c.resort();
      expect(c.state.players.map((p) => p.name).take(2), ['Kiran', 'Abe']);
    });

    test('clearing a rating, and a no-op when unchanged', () async {
      final c = cubit();
      await c.load();
      await c.rate('arjun', null);
      await c.rate('joel', 7);
      expect(repo.ratings, [('arjun', null)]);
      expect(c.state.player('arjun')!.rating, isNull);
    });

    test('a failed save rolls back and reports', () async {
      final c = cubit();
      await c.load();
      repo.failNext = const PlayersFailure(PlayersFailureKind.network);
      await c.rate('joel', 3);
      expect(c.state.player('joel')!.rating, 7);
      expect(c.state.failure, PlayersFailureKind.network);
      expect(c.state.failureCount, 1);

      repo.failNext = const PlayersFailure(PlayersFailureKind.network);
      await c.setPosition('joel', Position.def);
      expect(c.state.player('joel')!.position, Position.gk);
      expect(c.state.failureCount, 2);
    });

    test('position saves', () async {
      final c = cubit();
      await c.load();
      await c.setPosition('kiran', Position.def);
      expect(repo.positions, [('kiran', Position.def)]);
      expect(c.state.player('kiran')!.position, Position.def);
    });

    test('adding a player; a duplicate phone throws', () async {
      final c = cubit();
      await c.load();
      await c.add(name: 'Nikhil', position: Position.mid, rating: 6);
      expect(c.state.players, hasLength(6));
      expect(
        () => c.add(name: 'Dup', phone: '+919000000001'),
        throwsA(
          isA<PlayersFailure>().having(
            (f) => f.kind,
            'kind',
            PlayersFailureKind.duplicatePhone,
          ),
        ),
      );
    });
  });

  group('PlayersPage', () {
    late FakePlayersRepository repo;
    late FakeLinkLauncher launcher;

    Future<void> pump(WidgetTester tester, [List<GroupPlayer>? players]) async {
      tester.view.physicalSize = const Size(390, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      repo = FakePlayersRepository(players ?? squad());
      launcher = FakeLinkLauncher();
      await tester.pumpWidget(
        RepositoryProvider<LinkLauncher>.value(
          value: launcher,
          child: MaterialApp(
            theme: AppTheme.light(),
            home: BlocProvider(
              create: (_) =>
                  PlayersCubit(groups: FakeGroupRepository(), players: repo)
                    ..load(),
              child: const PlayersPage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Finder field(String label) => find.descendant(
      of: find.byWidgetPredicate(
        (w) => w is LabeledTextField && w.label == label,
      ),
      matching: find.byType(TextField),
    );

    testWidgets('list like the mockup', (tester) async {
      await pump(tester);
      expect(find.text('Players'), findsOneWidget);
      expect(find.textContaining(RegExp(r'^5 in ')), findsOneWidget);
      expect(find.text('Add'), findsOneWidget);
      expect(
        find.text('Ratings are private. Only you can see them.'),
        findsOneWidget,
      );
      for (final f in ['All', 'GK', 'DEF', 'MID', 'FWD']) {
        expect(find.widgetWithText(OutlinedButton, f), findsOneWidget);
      }
      expect(find.text('FWD · 18 games'), findsOneWidget);
      expect(find.text('MID · 22 games · you'), findsOneWidget);
      expect(find.text('Rate'), findsNWidgets(2));
      expect(
        find.text(
          '2 players to rate. Unrated players count as 5 in '
          'teams.',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('filter chips', (tester) async {
      await pump(tester);
      await tester.tap(find.widgetWithText(OutlinedButton, 'GK'));
      await tester.pumpAndSettle();
      expect(find.text('Joel'), findsOneWidget);
      expect(find.text('Arjun'), findsNothing);
    });

    testWidgets('rate a player from the sheet; WhatsApp', (tester) async {
      await pump(tester);
      await tester.tap(find.text('Arjun'));
      await tester.pumpAndSettle();
      expect(find.text('Skill rating'), findsOneWidget);
      expect(find.text('Only you see this'), findsOneWidget);
      expect(find.text('+91 90000 00001'), findsOneWidget);

      await tester.tap(find.widgetWithText(OutlinedButton, '6'));
      await tester.pump();
      expect(repo.ratings, [('arjun', 6)]);

      await tester.tap(find.text('WhatsApp'));
      expect(launcher.opened.single.phone, '+919000000001');

      await tester.tap(find.text('Clear rating'));
      await tester.pump();
      expect(repo.ratings.last, ('arjun', null));
    });

    testWidgets('rating buttons are labelled and big enough', (tester) async {
      await pump(tester);
      await tester.tap(find.text('Kiran'));
      await tester.pumpAndSettle();
      final size = tester.getSize(find.widgetWithText(OutlinedButton, '10'));
      expect(size.height, greaterThanOrEqualTo(44));
      final handle = tester.ensureSemantics();
      expect(find.bySemanticsLabel('7 out of 10'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('add a player', (tester) async {
      await pump(tester);
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add player'));
      await tester.pumpAndSettle();
      expect(find.text('Enter their name'), findsOneWidget);

      await tester.enterText(field('Name'), 'Nikhil');
      await tester.enterText(field('Phone number'), '90000 00001');
      await tester.tap(find.text('Add player'));
      await tester.pumpAndSettle();
      expect(
        find.text('Someone in your group already has this number'),
        findsOneWidget,
      );

      await tester.enterText(field('Phone number'), '');
      await tester.tap(find.text('Add player'));
      await tester.pumpAndSettle();
      expect(find.text('Nikhil added'), findsOneWidget);
      expect(find.text('Nikhil'), findsOneWidget);
    });

    testWidgets('no players yet', (tester) async {
      await pump(tester, []);
      expect(find.textContaining('No players yet'), findsOneWidget);
    });
  });
}
