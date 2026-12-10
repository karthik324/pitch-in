import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_in/features/games/domain/game.dart';
import 'package:pitch_in/features/join/domain/device_identity.dart';
import 'package:pitch_in/features/join/domain/join_repository.dart';
import 'package:pitch_in/features/join/presentation/join_cubit.dart';

import '../../helpers/join_fakes.dart';

const rohan = SavedPlayer(
  name: 'Rohan',
  phone: '+919876543210',
  position: Position.fwd,
);

void main() {
  late FakeJoinRepository repo;
  late FakeDeviceIdentity identity;

  JoinCubit cubit({String id = kGameId}) => JoinCubit(
    gameId: id,
    repository: repo,
    identity: identity,
    clock: () => DateTime(2026, 12, 10, 12),
  );

  setUp(() {
    repo = FakeJoinRepository(entries: players(3));
    identity = FakeDeviceIdentity();
  });

  group('load', () {
    test('a malformed id is not found without asking the server', () async {
      final c = cubit(id: 'abc');
      await c.load();
      expect(c.state.status, JoinStatus.notFound);
      expect(repo.fetchedWith, isEmpty);
    });

    test('a missing game is not found', () async {
      repo.exists = false;
      final c = cubit();
      await c.load();
      expect(c.state.status, JoinStatus.notFound);
    });

    test('a first visitor gets an empty form', () async {
      final c = cubit();
      await c.load();
      expect(c.state.status, JoinStatus.ready);
      expect(c.state.me, isNull);
      expect(c.state.name, '');
      expect(c.state.position, isNull);
      expect(repo.fetchedWith, [null]);
    });

    test('a known device fills the form and asks for its own entry', () async {
      identity.saved = rohan;
      final c = cubit();
      await c.load();
      expect(c.state.name, 'Rohan');
      expect(c.state.phone, '+919876543210');
      expect(c.state.position, Position.fwd);
      expect(repo.fetchedWith, ['+919876543210']);
    });

    test('a network failure shows retry, and retry works', () async {
      repo.failNext = const JoinFailure(JoinFailureKind.network);
      final c = cubit();
      await c.load();
      expect(c.state.status, JoinStatus.loadFailed);
      await c.load();
      expect(c.state.status, JoinStatus.ready);
    });

    test('live changes re-fetch; a failed refresh keeps the page', () async {
      final c = cubit();
      await c.load();
      repo.entries.addAll(players(1, from: 9));
      repo.pushChange();
      await pumpEventQueue();
      expect(c.state.data!.confirmed, hasLength(4));

      repo.failNext = const JoinFailure(JoinFailureKind.network);
      repo.pushChange();
      await pumpEventQueue();
      expect(c.state.status, JoinStatus.ready);
      expect(c.state.data!.confirmed, hasLength(4));
      await c.close();
    });
  });

  group('join', () {
    test('needs a name, a valid phone and a position', () async {
      final c = cubit();
      await c.load();
      await c.join();
      expect(c.state.showErrors, isTrue);
      expect(c.state.nameError, isNotNull);
      expect(c.state.phoneError, isNotNull);
      expect(c.state.positionError, isNotNull);

      c.phoneChanged('12345');
      expect(c.state.phoneError, 'Enter a valid phone number');
      expect(repo.calls, isEmpty);
    });

    test(
      'takes a slot, normalizes the phone and remembers the player',
      () async {
        final c = cubit();
        await c.load();
        c
          ..nameChanged('  Rohan ')
          ..phoneChanged('98765 43210')
          ..positionPicked(Position.def);
        await c.join();

        expect(repo.calls, ['join Rohan +919876543210 DEF']);
        expect(
          identity.saved,
          const SavedPlayer(
            name: 'Rohan',
            phone: '+919876543210',
            position: Position.def,
          ),
        );
        final me = c.state.me!;
        expect(me.isActive, isTrue);
        expect(me.role, ParticipationRole.confirmed);
        expect(me.paymentStatus, PaymentStatus.unpaid);
        expect(c.state.busy, isNull);
      },
    );

    test('becomes a backup when the slots are full', () async {
      repo = FakeJoinRepository(slots: 10, entries: players(10));
      identity.saved = rohan;
      final c = cubit();
      await c.load();
      expect(c.state.data!.joinsAsBackup, isTrue);
      await c.join();
      expect(c.state.me!.role, ParticipationRole.backup);
      expect(c.state.me!.backupOrder, 1);
    });

    test('a failure reports once per attempt and forgets nothing', () async {
      final c = cubit();
      await c.load();
      c
        ..nameChanged('Rohan')
        ..phoneChanged('9876543210')
        ..positionPicked(Position.mid);
      repo.failNext = const JoinFailure(JoinFailureKind.closed);
      await c.join();
      expect(c.state.failure, JoinFailureKind.closed);
      expect(c.state.failureCount, 1);
      expect(identity.saved, isNull);
      expect(c.state.name, 'Rohan');
      expect(c.state.busy, isNull);

      repo.failNext = const JoinFailure(JoinFailureKind.closed);
      await c.join();
      expect(c.state.failureCount, 2);
    });
  });

  group('after joining', () {
    setUp(() async {
      identity.saved = rohan;
      repo.entries.add(
        FakeEntry(
          id: 'me',
          name: 'Rohan',
          phone: rohan.phone,
          position: Position.fwd,
        ),
      );
    });

    test("I've paid becomes claimed", () async {
      final c = cubit();
      await c.load();
      await c.claimPayment();
      expect(repo.calls, ['claim +919876543210']);
      expect(c.state.me!.paymentStatus, PaymentStatus.claimed);
    });

    test('drop out with nobody waiting keeps owing', () async {
      final c = cubit();
      await c.load();
      await c.dropOut();
      expect(c.state.me!.state, ParticipationState.dropped);
      expect(c.state.me!.paymentStatus, PaymentStatus.unpaid);
    });

    test('drop out with one backup swaps them in', () async {
      repo.entries.add(
        FakeEntry(
          id: 'b1',
          name: 'Arjun',
          phone: '+919000000099',
          position: Position.gk,
          role: ParticipationRole.backup,
          backupOrder: 1,
        ),
      );
      final c = cubit();
      await c.load();
      await c.dropOut();
      expect(c.state.me!.state, ParticipationState.replaced);
      expect(c.state.me!.paymentStatus, PaymentStatus.notOwed);
      expect(c.state.data!.backups, isEmpty);
    });

    test('join again after dropping out', () async {
      final c = cubit();
      await c.load();
      await c.dropOut();
      await c.rejoin();
      expect(repo.calls.last, 'join Rohan +919876543210 FWD');
      expect(c.state.me!.isActive, isTrue);
    });

    test('"Not you?" forgets the device and shows an empty form', () async {
      final c = cubit();
      await c.load();
      await c.forgetMe();
      expect(identity.saved, isNull);
      expect(c.state.me, isNull);
      expect(c.state.name, '');
      expect(repo.fetchedWith.last, isNull);
    });
  });
}
