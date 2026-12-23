import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_in/app/theme/app_theme.dart';
import 'package:pitch_in/core/sharing/link_launcher.dart';
import 'package:pitch_in/core/widgets/labeled_text_field.dart';
import 'package:pitch_in/features/games/domain/game.dart';
import 'package:pitch_in/features/players/domain/group_player.dart';
import 'package:pitch_in/features/players/domain/players_repository.dart';
import 'package:pitch_in/features/players/domain/results_ratings.dart';
import 'package:pitch_in/features/players/presentation/players_cubit.dart';
import 'package:pitch_in/features/players/presentation/players_page.dart';
import 'package:pitch_in/features/players/presentation/widgets/remove_player_dialog.dart';

import '../../helpers/fakes.dart';
import '../../helpers/players_fakes.dart';

List<GroupPlayer> squad() => [
  gp('Arjun', pos: Position.fwd, rating: 8, games: 18, phone: '+919000000001'),
  gp('Abe', pos: Position.def), // never played
  gp('Vik', rating: 9, phone: '+919000000009', history: true, removed: true),
  gp('Karthik', pos: Position.mid, games: 22, organizer: true),
];

void main() {
  late FakePlayersRepository repo;
  PlayersCubit cubit() =>
      PlayersCubit(groups: FakeGroupRepository(), players: repo);

  setUp(() => repo = FakePlayersRepository(squad()));

  group('Copy', () {
    test('hide for players with games, delete for the rest', () {
      final arjun = squad()[0];
      final abe = squad()[1];
      expect(RemovePlayerCopy.title(arjun), 'Remove Arjun?');
      expect(RemovePlayerCopy.body(arjun), contains('past games, payments'));
      expect(RemovePlayerCopy.action(arjun), 'Remove');
      expect(RemovePlayerCopy.done(arjun), 'Arjun removed');
      expect(RemovePlayerCopy.title(abe), 'Delete Abe?');
      expect(RemovePlayerCopy.body(abe), contains('deleted for good'));
      expect(RemovePlayerCopy.action(abe), 'Delete');
      expect(RemovePlayerCopy.done(abe), 'Abe deleted');
    });
  });

  group('PlayersCubit', () {
    test('removed players are not listed', () async {
      final c = cubit();
      await c.load();
      expect(c.state.players.map((p) => p.name), isNot(contains('Vik')));
      expect(c.state.removed.single.name, 'Vik');
      await c.close();
    });

    test('remove hides and keeps history; undo brings them back', () async {
      final c = cubit();
      await c.load();
      expect(await c.remove('arjun'), isTrue);
      expect(c.state.player('arjun'), isNull);
      expect(repo.removals, ['arjun']);
      expect(repo.deletes, isEmpty);

      await c.undoRemove('arjun');
      expect(c.state.player('arjun')!.gamesPlayed, 18);
      expect(repo.restores, ['arjun']);
      await c.close();
    });

    test('a failed remove puts them back and reports it', () async {
      final c = cubit();
      await c.load();
      repo.failNext = const PlayersFailure(PlayersFailureKind.network);
      expect(await c.remove('arjun'), isFalse);
      expect(c.state.player('arjun'), isNotNull);
      expect(c.state.failure, PlayersFailureKind.network);
      await c.close();
    });

    test('delete only for players with no games, never yourself', () async {
      final c = cubit();
      await c.load();
      expect(await c.delete('arjun'), isFalse); // has games
      expect(await c.delete('karthik'), isFalse); // you
      expect(await c.remove('karthik'), isFalse);
      expect(repo.deletes, isEmpty);
      expect(repo.removals, isEmpty);

      expect(await c.delete('abe'), isTrue);
      expect(c.state.player('abe'), isNull);
      expect(repo.deletes, ['abe']);
      await c.close();
    });

    test('removing someone keeps the others\' results-based ratings', () async {
      repo.ratedGames = [
        RatedGame(
          kickoff: DateTime.utc(2026, 12, 1),
          teamA: const ['arjun', 'vik'],
          teamB: const ['abe', 'karthik'],
          scoreA: 1,
          scoreB: 3,
        ),
      ];
      final c = cubit();
      await c.load();
      final before = c.state.elo['abe'];
      await c.remove('arjun');
      expect(c.state.elo['abe']!.rating, closeTo(before!.rating, 1e-9));
      expect(c.state.elo['abe']!.games, before.games);
      await c.close();
    });

    test('adding a removed player\'s phone brings them back', () async {
      final c = cubit();
      await c.load();
      final added = await c.add(name: 'Vikram', phone: '+919000000009');
      expect(added!.restored, isTrue);
      final vik = c.state.player('vik')!;
      expect(vik.name, 'Vik'); // their name is kept
      expect(vik.rating, 9);
      expect(c.state.removed, isEmpty);
      await c.close();
    });
  });

  group('PlayersPage', () {
    Future<void> pump(WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        RepositoryProvider<LinkLauncher>.value(
          value: FakeLinkLauncher(),
          child: MaterialApp(
            theme: AppTheme.light(),
            home: BlocProvider(
              create: (_) => cubit()..load(),
              child: const PlayersPage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> openSheet(WidgetTester tester, String name) async {
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Remove from group'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
    }

    testWidgets('remove a player with games, then undo', (tester) async {
      await pump(tester);
      expect(find.textContaining(RegExp(r'^3 in ')), findsOneWidget);
      expect(find.text('Vik'), findsNothing);

      await openSheet(tester, 'Arjun');
      await tester.tap(find.text('Remove from group'));
      await tester.pumpAndSettle();
      expect(find.text('Remove Arjun?'), findsOneWidget);

      // Cancel changes nothing.
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(repo.removals, isEmpty);

      await tester.tap(find.text('Remove from group'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Remove'));
      await tester.pumpAndSettle();
      expect(find.text('Skill rating'), findsNothing); // sheet closed
      expect(find.text('Arjun removed'), findsOneWidget);
      expect(find.text('Arjun'), findsNothing);
      expect(find.textContaining(RegExp(r'^2 in ')), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('Arjun'), findsOneWidget);
      expect(repo.restores, ['arjun']);
    });

    testWidgets('delete a player who never played', (tester) async {
      await pump(tester);
      await openSheet(tester, 'Abe');
      await tester.tap(find.text('Remove from group'));
      await tester.pumpAndSettle();
      expect(find.text('Delete Abe?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Abe deleted'), findsOneWidget);
      expect(find.text('Undo'), findsNothing);
      expect(repo.deletes, ['abe']);
    });

    testWidgets('no remove button on your own row', (tester) async {
      await pump(tester);
      await tester.tap(find.text('Karthik'));
      await tester.pumpAndSettle();
      expect(find.text('Skill rating'), findsOneWidget);
      expect(find.text('Remove from group'), findsNothing);
    });

    testWidgets('adding a removed player says they are back', (tester) async {
      await pump(tester);
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      Finder field(String label) => find.descendant(
        of: find.byWidgetPredicate(
          (w) => w is LabeledTextField && w.label == label,
        ),
        matching: find.byType(TextField),
      );
      await tester.enterText(field('Name'), 'Vikram');
      await tester.enterText(field('Phone number'), '90000 00009');
      await tester.tap(find.text('Add player'));
      await tester.pumpAndSettle();
      expect(find.text('Vik is back, with their past games'), findsOneWidget);
      expect(find.text('Vik'), findsOneWidget);
    });
  });
}
