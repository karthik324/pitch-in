import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_in/features/games/domain/games_repository.dart';
import 'package:pitch_in/features/games/domain/new_game.dart';
import 'package:pitch_in/features/games/presentation/create/create_game_cubit.dart';

import '../../helpers/fakes.dart';
import '../../helpers/game_builders.dart';

void main() {
  final now = DateTime(2026, 12, 10, 18);
  late FakeGamesRepository games;
  late FakeClipboardService clipboard;
  var ids = 0;

  setUp(() {
    games = FakeGamesRepository();
    clipboard = FakeClipboardService();
  });

  CreateGameCubit build({bool withLink = true}) => CreateGameCubit(
    groups: FakeGroupRepository(),
    games: games,
    clipboard: clipboard,
    clock: () => now,
    joinLinkFor: withLink
        ? (id) => Uri.parse('https://pitchin.app/join/$id')
        : (_) => null,
    newId: () => 'id-${++ids}',
  );

  Future<CreateGameCubit> filled({bool withLink = true}) async {
    final c = build(withLink: withLink);
    await c.load();
    c
      ..turfChanged(' Kickers ')
      ..dateChanged(DateTime(2026, 12, 13))
      ..timeChanged(const Kickoff(7, 0))
      ..costChanged('2,800');
    return c;
  }

  test('pre-fills from the last game and is not dirty yet', () async {
    games.games = [
      game(at: DateTime(2026, 12, 6, 7), turf: 'Kickers', totalCost: 280000),
    ];
    final c = build();
    await c.load();
    expect(c.state.status, CreateGameStatus.ready);
    expect(c.state.form.turf, 'Kickers');
    expect(c.state.form.costRupees, 2800);
    expect(c.state.isDirty, isFalse);
    c.turfChanged('Other');
    expect(c.state.isDirty, isTrue);
    await c.close();
  });

  test('a failed pre-fill still gives a blank form', () async {
    games.prefillError = Exception('offline');
    final c = build();
    await c.load();
    expect(c.state.status, CreateGameStatus.ready);
    expect(c.state.form, const NewGameForm());
    await c.close();
  });

  test('invalid form shows errors and creates nothing', () async {
    final c = build();
    await c.load();
    await c.submit();
    expect(c.state.showErrors, isTrue);
    expect(games.createIds, isEmpty);
    await c.close();
  });

  test('creates the game and copies the announcement', () async {
    final c = await filled();
    await c.submit();
    expect(c.state.status, CreateGameStatus.created);
    expect(c.state.announcementCopied, isTrue);
    final g = games.created.single;
    expect(g.turf, 'Kickers');
    expect(g.dateTime, DateTime(2026, 12, 13, 7));
    expect(g.slots, 14);
    expect(g.totalCost, 280000);
    expect(
      clipboard.copied.single,
      contains('https://pitchin.app/join/${g.id}'),
    );
    expect(clipboard.copied.single, contains('₹200 each'));
    await c.close();
  });

  test(
    'without a join link the game is still created, nothing copied',
    () async {
      final c = await filled(withLink: false);
      await c.submit();
      expect(c.state.status, CreateGameStatus.created);
      expect(c.state.announcementCopied, isFalse);
      expect(clipboard.copied, isEmpty);
      await c.close();
    },
  );

  test('retry after a dropped connection reuses the id: one game', () async {
    games
      ..createFailure = const CreateGameFailure(CreateGameFailureKind.network)
      ..createsDespiteFailure = true;
    final c = await filled();
    await c.submit();
    expect(c.state.failure?.kind, CreateGameFailureKind.network);
    expect(c.state.status, CreateGameStatus.ready);

    await c.submit();
    expect(c.state.status, CreateGameStatus.created);
    expect(games.createIds.toSet(), hasLength(1));
    expect(games.created, hasLength(1));
    await c.close();
  });
}
