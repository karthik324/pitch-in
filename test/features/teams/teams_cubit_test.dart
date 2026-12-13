import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_in/features/games/domain/game.dart';
import 'package:pitch_in/features/teams/domain/teams_data.dart';
import 'package:pitch_in/features/teams/presentation/teams_cubit.dart';
import 'package:team_balancer/team_balancer.dart';

import '../../helpers/teams_fakes.dart';

List<RosterPlayer> eight() => [
  rp('g1', pos: Position.gk, skill: 6),
  rp('g2', pos: Position.gk, skill: 6),
  rp('d1', pos: Position.def, skill: 7),
  rp('d2', pos: Position.def, skill: 5),
  rp('m1', pos: Position.mid, skill: 8),
  rp('m2', pos: Position.mid, skill: 4),
  rp('f1', pos: Position.fwd),
  rp('f2', pos: Position.fwd),
];

Set<String> ids(Iterable<BalancePlayer> t) => t.map((p) => p.id).toSet();

void main() {
  late FakeTeamsRepository repo;
  var calls = 0;

  TeamsCubit cubit() => TeamsCubit(
    gameId: 'g1',
    repository: repo,
    balancer: (players, avoid) async {
      calls++;
      return balance(players, avoid: avoid, random: Random(calls));
    },
  );

  setUp(() {
    calls = 0;
    repo = FakeTeamsRepository(teamsData(eight()));
  });

  test('first visit: makes balanced teams and saves them', () async {
    final c = cubit();
    await c.load();
    await pumpEventQueue();

    expect(c.state.status, TeamsStatus.ready);
    final s = c.state.split!;
    expect(s.teamA, hasLength(4));
    expect(s.positionsMatched, isTrue);
    // Positions matched, the best possible is 22 vs 24; variety allows +1.
    expect(s.skillGap, lessThanOrEqualTo(3));
    expect(c.state.unrated, 2);
    expect(repo.saves, hasLength(1));
    expect(repo.saves.single.blue.toSet(), ids(s.teamA));
    expect(c.state.save, SaveStatus.saved);
    await c.close();
  });

  test('unrated players count as 5', () async {
    repo.data = teamsData([
      for (final id in ['a', 'b', 'c', 'd']) rp(id),
    ]);
    final c = cubit();
    await c.load();
    expect(c.state.split!.skillA, 10);
    expect(c.state.split!.skillB, 10);
    await c.close();
  });

  test('saved teams are shown as they were, without rebalancing', () async {
    const saved = SavedTeams(
      blue: ['g1', 'd1', 'm1', 'f1'],
      white: ['g2', 'd2', 'm2', 'f2'],
    );
    repo.data = teamsData(eight(), saved: saved);
    final c = cubit();
    await c.load();
    expect(calls, 0);
    expect(c.state.split!.teamA.map((p) => p.id), saved.blue);
    expect(repo.saves, isEmpty);
    await c.close();
  });

  test('fewer than 4 players: no teams', () async {
    repo.data = teamsData([rp('a'), rp('b'), rp('c')]);
    final c = cubit();
    await c.load();
    expect(c.state.status, TeamsStatus.tooFew);
    expect(calls, 0);
    await c.close();
  });

  test('a missing game and a failed load', () async {
    repo.data = null;
    final c = cubit();
    await c.load();
    expect(c.state.status, TeamsStatus.notFound);

    repo.fetchError = Exception('offline');
    await c.load();
    expect(c.state.status, TeamsStatus.failed);
    await c.close();
  });

  test('reshuffle gives different teams and saves them', () async {
    final c = cubit();
    await c.load();
    final before = c.state.split!;
    await c.reshuffle();
    await pumpEventQueue();
    expect(c.state.split!.samePartition(before), isFalse);
    expect(repo.saves, hasLength(2));
    await c.close();
  });

  group('tap to swap', () {
    late TeamsCubit c;
    const saved = SavedTeams(
      blue: ['g1', 'd1', 'm1', 'f1'],
      white: ['g2', 'd2', 'm2', 'f2'],
    );

    setUp(() async {
      repo.data = teamsData(eight(), saved: saved);
      c = cubit();
      await c.load();
    });
    tearDown(() => c.close());

    test('select, then a player on the other team swaps them', () async {
      c.tap('m1');
      expect(c.state.selected, 'm1');
      c.tap('m2');
      await pumpEventQueue();
      expect(c.state.selected, isNull);
      expect(ids(c.state.split!.teamA), {'g1', 'd1', 'm2', 'f1'});
      expect(repo.saves.last.white, ['g2', 'd2', 'm1', 'f2']);
    });

    test('tapping the same player deselects; same team moves selection', () {
      c.tap('m1');
      c.tap('m1');
      expect(c.state.selected, isNull);
      c.tap('m1');
      c.tap('d1');
      expect(c.state.selected, 'd1');
      expect(repo.saves, isEmpty);
    });
  });

  group('players change', () {
    const saved = SavedTeams(
      blue: ['g1', 'd1', 'm1', 'f1'],
      white: ['g2', 'd2', 'm2', 'f2'],
    );

    test('a backup who swaps in takes the spot; Rebalance clears it', () async {
      repo.data = teamsData(eight(), saved: saved);
      final c = cubit();
      await c.load();

      final now = [
        for (final p in eight())
          if (p.playerId != 'm1') p,
        rp('n', name: 'Nikhil', pos: Position.mid, skill: 6),
      ];
      repo.data = teamsData(
        now,
        saved: saved,
        replacements: {'m1': 'n'},
        extraNames: {'m1': 'Rahul'},
      );
      repo.pushChange();
      await pumpEventQueue();

      expect(c.state.split!.teamA.map((p) => p.id), ['g1', 'd1', 'n', 'f1']);
      expect(c.state.changes, ["Nikhil took Rahul's place"]);
      expect(repo.saves.last.blue, ['g1', 'd1', 'n', 'f1']);

      await c.rebalance();
      expect(c.state.changes, isEmpty);
      await c.close();
    });

    test('a saved lineup that is out of date is fixed on open', () async {
      repo.data = teamsData([...eight(), rp('x', name: 'Xavi')], saved: saved);
      final c = cubit();
      await c.load();
      await pumpEventQueue();
      expect(c.state.changes, ['Xavi added to Blue']);
      expect(c.state.split!.teamA, hasLength(5));
      expect(repo.saves, hasLength(1));
      await c.close();
    });

    test('dropping below 4 players shows the message', () async {
      final c = cubit();
      await c.load();
      repo.data = teamsData([rp('g1'), rp('g2'), rp('d1')]);
      repo.pushChange();
      await pumpEventQueue();
      expect(c.state.status, TeamsStatus.tooFew);
      await c.close();
    });
  });

  test('a failed save shows retry, and retry saves', () async {
    repo.saveError = Exception('offline');
    final c = cubit();
    await c.load();
    await pumpEventQueue();
    expect(c.state.save, SaveStatus.failed);

    repo.saveError = null;
    c.retrySave();
    await pumpEventQueue();
    expect(c.state.save, SaveStatus.saved);
    expect(repo.saves, hasLength(1));
    await c.close();
  });

  test('saves happen in order', () async {
    final c = cubit();
    await c.load();
    await c.reshuffle();
    c.tap(c.state.split!.teamA.first.id);
    c.tap(c.state.split!.teamB.first.id);
    await pumpEventQueue();
    final last = c.state.split!;
    expect(repo.saves.last.blue, [for (final p in last.teamA) p.id]);
    expect(c.state.data!.status, GameStatus.full);
    await c.close();
  });
}
