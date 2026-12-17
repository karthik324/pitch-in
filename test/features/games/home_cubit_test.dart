import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_in/features/games/presentation/home/home_cubit.dart';

import '../../helpers/fakes.dart';
import '../../helpers/game_builders.dart';

void main() {
  final now = DateTime(2026, 12, 10, 18);

  HomeCubit build(FakeGamesRepository games, {FakeGroupRepository? groups}) =>
      HomeCubit(
        groups: groups ?? FakeGroupRepository(),
        games: games,
        clock: () => now,
        joinLinkFor: (id) => Uri.parse('https://pitchin.app/join/$id'),
        debounce: Duration.zero,
      );

  test('loads the group and its games', () async {
    final repo = FakeGamesRepository([
      game(at: now.add(const Duration(days: 3)), people: mockupPeople()),
    ]);
    final c = build(repo);
    await c.load();
    expect(c.state.status, HomeStatus.loaded);
    expect(c.state.group?.name, 'Sunday Ballers');
    expect(c.state.overview.next?.id, 'g1');
    await c.close();
  });

  test('fails cleanly and can retry', () async {
    final groups = FakeGroupRepository()..error = Exception('offline');
    final c = build(FakeGamesRepository(), groups: groups);
    await c.load();
    expect(c.state.status, HomeStatus.failed);
    groups.error = null;
    await c.load();
    expect(c.state.status, HomeStatus.loaded);
    await c.close();
  });

  test('a realtime change re-fetches', () async {
    final repo = FakeGamesRepository();
    final c = build(repo);
    await c.load();
    expect(c.state.overview.isEmpty, isTrue);

    repo.games = [game(at: now.add(const Duration(days: 1)))];
    repo.emitChange();
    await c.stream.firstWhere((s) => s.games.isNotEmpty);
    expect(repo.fetchCount, 2);
    await c.close();
  });

  test('a failed refresh keeps what is on screen', () async {
    final repo = FakeGamesRepository([
      game(at: now.add(const Duration(days: 1))),
    ]);
    final c = build(repo);
    await c.load();
    repo.error = Exception('offline');
    await c.refresh();
    expect(c.state.status, HomeStatus.loaded);
    expect(c.state.games, hasLength(1));
    await c.close();
  });

  test('no refresh once signed out (deleting the account)', () async {
    final repo = FakeGamesRepository([
      game(at: now.add(const Duration(days: 1))),
    ]);
    var signedIn = true;
    final c = HomeCubit(
      groups: FakeGroupRepository(),
      games: repo,
      clock: () => now,
      signedIn: () => signedIn,
      debounce: Duration.zero,
    );
    await c.load();
    expect(repo.fetchCount, 1);

    signedIn = false;
    repo.emitChange(); // its games being deleted
    await Future<void>.delayed(Duration.zero);
    await c.refresh();
    expect(repo.fetchCount, 1);
    expect(c.state.games, hasLength(1));
    await c.close();
  });

  test('announcement is null without a join link', () async {
    final c = HomeCubit(
      groups: FakeGroupRepository(),
      games: FakeGamesRepository(),
      clock: () => now,
      joinLinkFor: (_) => null,
    );
    expect(c.announcementFor(game(at: now)), isNull);
    expect(
      build(FakeGamesRepository()).announcementFor(game(at: now)),
      contains('https://pitchin.app/join/g1'),
    );
    await c.close();
  });
}
