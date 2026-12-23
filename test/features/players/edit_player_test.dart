import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_in/app/theme/app_theme.dart';
import 'package:pitch_in/core/sharing/link_launcher.dart';
import 'package:pitch_in/features/games/presentation/home/home_cubit.dart';
import 'package:pitch_in/features/players/domain/players_repository.dart';
import 'package:pitch_in/features/players/presentation/players_cubit.dart';
import 'package:pitch_in/features/players/presentation/widgets/edit_player_sheet.dart';
import 'package:pitch_in/features/players/presentation/widgets/player_fields.dart';
import 'package:pitch_in/features/players/presentation/widgets/player_sheets.dart';

import '../../helpers/fakes.dart';
import '../../helpers/players_fakes.dart';

void main() {
  FakePlayersRepository repo() => FakePlayersRepository([
    gp('Arjun', phone: '+919811111111'),
    gp('Joel'),
    gp('Karthik', phone: '+919876543210', organizer: true),
  ]);

  group('PlayersCubit', () {
    test('edit saves name and phone and updates the list', () async {
      final players = repo();
      final cubit = PlayersCubit(
        groups: FakeGroupRepository(),
        players: players,
      );
      await cubit.load();
      await cubit.edit('joel', name: 'Joel K', phone: '+919822222222');
      await Future<void>.delayed(Duration.zero);
      final joel = cubit.state.player('joel')!;
      expect((joel.name, joel.phone), ('Joel K', '+919822222222'));
      expect(cubit.state.stats.containsKey('joel'), isTrue);

      // Clearing another player's phone is allowed.
      await cubit.edit('joel', name: 'Joel K');
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.player('joel')!.phone, isNull);
      await cubit.close();
    });

    test('a failed edit throws and changes nothing', () async {
      final players = repo()
        ..failNext = const PlayersFailure(PlayersFailureKind.network);
      final cubit = PlayersCubit(
        groups: FakeGroupRepository(),
        players: players,
      );
      await cubit.load();
      await expectLater(
        cubit.edit('joel', name: 'Joel K'),
        throwsA(isA<PlayersFailure>()),
      );
      expect(cubit.state.player('joel')!.name, 'Joel');
      await cubit.close();
    });
  });

  test('the Games greeting follows an edit to your own name', () async {
    final players = repo();
    final home = HomeCubit(
      groups: FakeGroupRepository(),
      games: FakeGamesRepository(),
      playerEdits: players.edited,
    );
    await home.load();
    expect(home.state.group!.organizerName, 'Karthik Dileep');

    await players.updatePlayer('joel', name: 'Joel K');
    await Future<void>.delayed(Duration.zero);
    expect(home.state.group!.organizerName, 'Karthik Dileep');

    await players.updatePlayer('karthik', name: 'KD', phone: '+919876543210');
    await Future<void>.delayed(Duration.zero);
    expect(home.state.group!.organizerName, 'KD');
    await home.close();
  });

  group('Player sheet → Edit', () {
    late FakePlayersRepository players;

    Future<PlayersCubit> open(WidgetTester tester, String id) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      players = repo();
      final cubit = PlayersCubit(
        groups: FakeGroupRepository(),
        players: players,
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
                    onPressed: () => showPlayerSheet(context, id),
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
      await tester.tap(find.byTooltip('Edit name and phone'));
      await tester.pumpAndSettle();
      return cubit;
    }

    Finder field(int i) => find
        .descendant(
          of: find.byType(EditPlayerSheet),
          matching: find.byType(TextField),
        )
        .at(i);

    testWidgets('renames, and warns when the number changes', (tester) async {
      final cubit = await open(tester, 'arjun');
      expect(find.text('Edit player'), findsOneWidget);
      expect(find.widgetWithText(TextField, '+91 98111 11111'), findsOneWidget);
      expect(find.text(EditPlayerSheet.phoneChangedNote), findsNothing);

      await tester.enterText(field(1), '98222 22222');
      await tester.pump();
      expect(find.text(EditPlayerSheet.phoneChangedNote), findsOneWidget);

      // Someone else's number.
      await tester.enterText(field(1), '98765 43210');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text(PlayerFields.phoneTaken), findsOneWidget);

      await tester.enterText(field(0), '  Arjun M ');
      await tester.enterText(field(1), '98222 22222');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.byType(EditPlayerSheet), findsNothing);
      expect(players.edits.last.name, 'Arjun M');
      expect(players.edits.last.phone, '+919822222222');
      // The player sheet behind shows the new details.
      expect(find.text('Arjun M'), findsOneWidget);
      expect(find.text('+91 98222 22222'), findsOneWidget);
      await cubit.close();
    });

    testWidgets('a blank name is not saved; unchanged just closes', (
      tester,
    ) async {
      final cubit = await open(tester, 'joel');
      await tester.enterText(field(0), ' ');
      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(find.text('Enter their name'), findsOneWidget);
      expect(players.edits, isEmpty);

      await tester.enterText(field(0), 'Joel');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.byType(EditPlayerSheet), findsNothing);
      expect(players.edits, isEmpty);
      await cubit.close();
    });

    testWidgets('a failed save keeps the sheet open', (tester) async {
      final cubit = await open(tester, 'joel');
      players.failNext = const PlayersFailure(PlayersFailureKind.network);
      await tester.enterText(field(0), 'Joel K');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.byType(EditPlayerSheet), findsOneWidget);
      expect(
        find.text("Couldn't save. Check your connection."),
        findsOneWidget,
      );
      await cubit.close();
    });

    testWidgets('your own row asks for your details, phone required', (
      tester,
    ) async {
      final cubit = await open(tester, 'karthik');
      expect(find.text('Edit your details'), findsOneWidget);
      await tester.enterText(field(1), '');
      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(find.text('Enter a phone number'), findsOneWidget);
      await cubit.close();
    });
  });
}
