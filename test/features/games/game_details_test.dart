import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_in/core/sharing/link_launcher.dart';
import 'package:pitch_in/features/games/domain/game.dart';
import 'package:pitch_in/features/games/domain/game_details.dart';
import 'package:pitch_in/features/games/domain/game_messages.dart';

import '../../helpers/game_builders.dart';

void main() {
  final kickoff = DateTime(2026, 12, 13, 7);

  GameDetails details(List<Participation> people) =>
      GameDetails(game(at: kickoff, people: people));

  test('confirmed: organizer first, then by join order', () {
    final d = details([
      part(name: 'Vishnu'),
      part(name: 'Karthik', organizer: true),
      part(name: 'Joel'),
    ]);
    expect(d.confirmed.map((p) => p.name), ['Karthik', 'Vishnu', 'Joel']);
  });

  test('subtitles: position, Organizer, from backups', () {
    final arjun = part(name: 'Arjun', position: Position.fwd, id: 'arjun');
    final d = details([
      part(name: 'Karthik', position: Position.mid, organizer: true),
      arjun,
      part(
        name: 'Rahul',
        state: ParticipationState.replaced,
        pay: PaymentStatus.notOwed,
        replacedBy: arjun.playerId,
      ),
    ]);
    expect(d.subtitle(d.confirmed[0]), 'MID · Organizer');
    expect(d.subtitle(arjun), 'FWD · from backups');
  });

  test('backups in line order; swap only into an open dropout', () {
    final b2 = part(
      role: ParticipationRole.backup,
      backupOrder: 2,
      pay: PaymentStatus.notOwed,
    );
    final b1 = part(
      role: ParticipationRole.backup,
      backupOrder: 1,
      pay: PaymentStatus.notOwed,
    );
    expect(details([b2, b1]).backups, [b1, b2]);
    expect(details([b2, b1]).canSwap, isFalse);

    final d = details([
      b2,
      b1,
      part(
        state: ParticipationState.dropped,
        droppedAt: kickoff.subtract(const Duration(hours: 8)),
      ),
    ]);
    expect(d.canSwap, isTrue);
    expect(d.openDropouts, hasLength(1));
  });

  test('dropouts: latest first; hours before kickoff', () {
    final early = part(
      state: ParticipationState.dropped,
      droppedAt: kickoff.subtract(const Duration(days: 2)),
    );
    final late = part(
      state: ParticipationState.replaced,
      pay: PaymentStatus.notOwed,
      droppedAt: kickoff.subtract(const Duration(hours: 8, minutes: 30)),
      late: true,
    );
    final d = details([early, late]);
    expect(d.dropouts, [late, early]);
    expect(d.hoursBeforeKickoff(late), 8);
    expect(d.openDropouts, [early]);
  });

  test('payment groups follow who owes', () {
    final d = details([
      part(name: 'A', pay: PaymentStatus.confirmed),
      part(name: 'B', pay: PaymentStatus.claimed),
      part(name: 'C'),
      part(name: 'D', state: ParticipationState.dropped), // still owes
      part(
        name: 'E',
        state: ParticipationState.replaced,
        pay: PaymentStatus.notOwed,
      ),
      part(
        name: 'F',
        role: ParticipationRole.backup,
        pay: PaymentStatus.notOwed,
      ),
    ]);
    expect(d.paid.map((p) => p.name), ['A']);
    expect(d.waitingToConfirm.map((p) => p.name), ['B']);
    expect(d.unpaid.map((p) => p.name), ['C', 'D']);
    expect(d.stillToPay.map((p) => p.name), ['C', 'D', 'B']);
  });

  group('messages', () {
    final g = game(at: kickoff, turf: 'Kickers');
    final now = DateTime(2026, 12, 10, 18);

    test('payment reminder lists names and the link', () {
      expect(
        GameMessages.paymentReminder(
          g,
          names: ['Arjun', 'Aditya'],
          joinLink: Uri.parse('https://pitchin.app/join/g1'),
          now: now,
        ),
        '💰 Payment reminder · Sun · 7:00 AM at Kickers\n'
        '₹200 each. Still to pay:\n'
        '• Arjun\n'
        '• Aditya\n'
        '\n'
        'Paid already? Tap "I\'ve paid" on the join link: '
        'https://pitchin.app/join/g1',
      );
      expect(
        GameMessages.paymentReminder(
          g,
          names: ['Arjun'],
          joinLink: null,
          now: now,
        ),
        isNot(contains('join link')),
      );
    });

    test("you're in, and the group swap note", () {
      expect(
        GameMessages.youreIn(g, now: now),
        "You're in for Sun · 7:00 AM at Kickers! ⚽ Share is ₹200.",
      );
      expect(
        GameMessages.backupIn(dropped: 'Rahul', joined: 'Arjun'),
        '🔁 Rahul dropped out, Arjun is in from the backups.',
      );
    });

    test('wa.me link uses digits only and encodes the text', () {
      expect(
        SystemLinkLauncher.whatsAppUri(
          '+91 98765 43210',
          text: "You're in!",
        ).toString(),
        'https://wa.me/919876543210?text=You%27re+in%21',
      );
    });
  });
}
