import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_in/features/players/domain/players_repository.dart';
import 'package:pitch_in/features/players/presentation/players_cubit.dart';

import '../../helpers/fakes.dart';
import '../../helpers/players_fakes.dart';

void main() {
  late FakePlayersRepository players;
  late FakeGamesRepository games;
  var signedIn = true;

  PlayersCubit cubit() => PlayersCubit(
    groups: FakeGroupRepository(),
    players: players,
    changes: games.changes,
    signedIn: () => signedIn,
    debounce: Duration.zero,
  );

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 5));

  setUp(() {
    players = FakePlayersRepository([gp('Karthik', organizer: true)]);
    games = FakeGamesRepository();
    signedIn = true;
  });

  test('a player joining from the link shows without a refresh', () async {
    final c = cubit();
    await c.load();
    expect(c.state.players.map((p) => p.name), ['Karthik']);

    // join_game adds the player and their participation; realtime pings.
    players.players.add(gp('Arjun'));
    games.emitChange();
    await settle();
    expect(
      c.state.players.map((p) => p.name),
      containsAll(['Karthik', 'Arjun']),
    );
    await c.close();
  });

  test('a failed live refresh keeps the list and shows nothing', () async {
    final c = cubit();
    await c.load();
    players.failFetch = true;
    games.emitChange();
    await settle();
    expect(c.state.status, PlayersStatus.ready);
    expect(c.state.players, hasLength(1));
    expect(c.state.failureCount, 0);
    await c.close();
  });

  test('no refresh once signed out', () async {
    final c = cubit();
    await c.load();
    signedIn = false;
    players.players.add(gp('Arjun'));
    games.emitChange();
    await settle();
    expect(c.state.players, hasLength(1));
    await c.close();
  });

  test('a pull-to-refresh failure is still reported', () async {
    final c = cubit();
    await c.load();
    players.failFetch = true;
    await c.refresh();
    expect(c.state.failure, PlayersFailureKind.network);
    await c.close();
  });
}
