import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_in/features/games/domain/game.dart';
import 'package:pitch_in/features/games/presentation/details/game_details_cubit.dart';

import '../../helpers/fakes.dart';
import '../../helpers/game_builders.dart';

void main() {
  final kickoff = DateTime(2026, 12, 13, 7);
  late FakeGameDetailsRepository repo;
  late FakeClipboardService clipboard;

  GameDetailsCubit build() => GameDetailsCubit(
    gameId: 'g1',
    repository: repo,
    clipboard: clipboard,
    clock: () => DateTime(2026, 12, 10, 18),
    joinLinkFor: (id) => Uri.parse('https://pitchin.app/join/$id'),
    debounce: Duration.zero,
  );

  setUp(() => clipboard = FakeClipboardService());

  test('loads, or reports a missing game', () async {
    repo = FakeGameDetailsRepository(game(at: kickoff));
    final c = build();
    await c.load();
    expect(c.state.status, GameDetailsStatus.loaded);

    repo.game = null;
    await c.load();
    expect(c.state.status, GameDetailsStatus.notFound);
    await c.close();
  });

  test('confirm a claim, then undo', () async {
    final sanjay = part(name: 'Sanjay', pay: PaymentStatus.claimed);
    repo = FakeGameDetailsRepository(game(at: kickoff, people: [sanjay]));
    final c = build();
    await c.load();

    expect(await c.markPaid(sanjay), isTrue);
    expect(c.state.details!.paid.single.name, 'Sanjay');
    expect(c.state.busy, isEmpty);

    expect(await c.markUnpaid(c.state.details!.paid.single), isTrue);
    expect(c.state.details!.unpaid.single.name, 'Sanjay');
    await c.close();
  });

  test('a failed write reports false and clears busy', () async {
    final p = part();
    repo = FakeGameDetailsRepository(game(at: kickoff, people: [p]))
      ..writeError = Exception('offline');
    final c = build();
    await c.load();
    expect(await c.markPaid(p), isFalse);
    expect(c.state.busy, isEmpty);
    await c.close();
  });

  test('swap in fills the oldest open slot', () async {
    final rahul = part(
      name: 'Rahul',
      state: ParticipationState.dropped,
      droppedAt: kickoff.subtract(const Duration(hours: 8)),
    );
    final nikhil = part(
      name: 'Nikhil',
      role: ParticipationRole.backup,
      backupOrder: 1,
      pay: PaymentStatus.notOwed,
    );
    final faiz = part(
      name: 'Faiz',
      role: ParticipationRole.backup,
      backupOrder: 2,
      pay: PaymentStatus.notOwed,
    );
    repo = FakeGameDetailsRepository(
      game(at: kickoff, people: [rahul, nikhil, faiz]),
    );
    final c = build();
    await c.load();

    final swap = await c.swapIn(faiz); // organizer picks the second in line
    expect(swap?.joined.name, 'Faiz');
    expect(swap?.dropped.name, 'Rahul');
    final d = c.state.details!;
    expect(d.confirmed.map((p) => p.name), ['Faiz']);
    expect(d.backups.map((p) => p.name), ['Nikhil']);
    expect(d.dropouts.single.state, ParticipationState.replaced);
    expect(d.canSwap, isFalse);
    await c.close();
  });

  test('dropping out with one backup swaps automatically', () async {
    final rahul = part(name: 'Rahul', phone: '+919800000001');
    final arjun = part(
      name: 'Arjun',
      role: ParticipationRole.backup,
      backupOrder: 1,
      pay: PaymentStatus.notOwed,
      phone: '+919800000002',
    );
    repo = FakeGameDetailsRepository(game(at: kickoff, people: [rahul, arjun]))
      ..now = kickoff.subtract(const Duration(hours: 5));
    final c = build();
    await c.load();

    final (ok, swap) = await c.dropOut(rahul);
    expect(ok, isTrue);
    expect(swap?.joined.name, 'Arjun');
    final dropped = c.state.details!.dropouts.single;
    expect(dropped.lateDropout, isTrue);
    expect(dropped.paymentStatus, PaymentStatus.notOwed);
    await c.close();
  });

  test('dropping out with no backup: still owes, no swap', () async {
    final rahul = part(name: 'Rahul', phone: '+919800000001');
    repo = FakeGameDetailsRepository(game(at: kickoff, people: [rahul]));
    final c = build();
    await c.load();
    final (ok, swap) = await c.dropOut(rahul);
    expect(ok, isTrue);
    expect(swap, isNull);
    expect(c.state.details!.unpaid.single.name, 'Rahul');
    await c.close();
  });

  test('reminder copies unpaid names; nothing when all paid', () async {
    repo = FakeGameDetailsRepository(
      game(
        at: kickoff,
        people: [
          part(name: 'Arjun'),
          part(name: 'Vishnu', pay: PaymentStatus.confirmed),
        ],
      ),
    );
    final c = build();
    await c.load();
    expect(await c.copyReminder(), isTrue);
    expect(clipboard.copied.single, contains('• Arjun'));
    expect(clipboard.copied.single, isNot(contains('Vishnu')));

    repo.game = game(
      at: kickoff,
      people: [part(pay: PaymentStatus.confirmed)],
    );
    await c.refresh();
    expect(await c.copyReminder(), isFalse);
    await c.close();
  });

  test('live: a change re-fetches', () async {
    repo = FakeGameDetailsRepository(game(at: kickoff));
    final c = build();
    await c.load();
    repo.game = game(
      at: kickoff,
      people: [part(name: 'New')],
    );
    repo.emitChange();
    await c.stream.firstWhere((s) => s.game!.participations.isNotEmpty);
    await c.close();
  });
}
