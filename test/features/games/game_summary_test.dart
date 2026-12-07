import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_in/features/games/domain/game.dart';
import 'package:pitch_in/features/games/domain/game_summary.dart';

import '../../helpers/game_builders.dart';

void main() {
  final kickoff = DateTime(2026, 12, 13, 7);

  group('GameSummary', () {
    test('matches the mockup: 12 of 14, 2 backups, ₹1,600 of ₹2,400', () {
      final s = GameSummary(game(at: kickoff, people: mockupPeople()));
      expect(s.filledSlots, 12);
      expect(s.openSlots, 2);
      expect(s.backups, 2);
      expect(s.owingCount, 12);
      expect(s.paidCount, 8);
      expect(s.unpaidCount, 4);
      expect(s.claimedCount, 1);
      expect(s.collected, 160000);
      expect(s.expected, 240000);
      expect(s.collectedFraction, closeTo(2 / 3, 1e-9));
    });

    test('a dropout who was not replaced still owes', () {
      final s = GameSummary(
        game(
          at: kickoff,
          people: [part(state: ParticipationState.dropped)],
        ),
      );
      expect(s.filledSlots, 0); // their slot is open
      expect(s.owingCount, 1);
      expect(s.unpaidCount, 1);
    });

    test('a replaced dropout owes nothing; the replacement does', () {
      final s = GameSummary(
        game(
          at: kickoff,
          people: [
            part(
              state: ParticipationState.replaced,
              pay: PaymentStatus.notOwed,
            ),
            part(), // backup swapped in, now confirmed
          ],
        ),
      );
      expect(s.owingCount, 1);
      expect(s.filledSlots, 1);
    });

    test('backups never owe and never fill slots', () {
      final s = GameSummary(
        game(
          at: kickoff,
          people: [
            part(role: ParticipationRole.backup, pay: PaymentStatus.notOwed),
          ],
        ),
      );
      expect(s.owingCount, 0);
      expect(s.filledSlots, 0);
      expect(s.backups, 1);
    });

    test('claimed payments count as unpaid until confirmed', () {
      final s = GameSummary(
        game(
          at: kickoff,
          people: [part(pay: PaymentStatus.claimed)],
        ),
      );
      expect(s.unpaidCount, 1);
      expect(s.collected, 0);
    });

    test('an empty game has no progress and no division by zero', () {
      final s = GameSummary(game(at: kickoff));
      expect(s.collectedFraction, 0);
      expect(s.filledFraction, 0);
    });
  });

  group('GamesOverview', () {
    final now = DateTime(2026, 12, 10, 18);

    test('next is the soonest upcoming game; the rest are later', () {
      final o = GamesOverview([
        game(id: 'far', at: now.add(const Duration(days: 10))),
        game(id: 'soon', at: now.add(const Duration(days: 3))),
      ], now: now);
      expect(o.next?.id, 'soon');
      expect(o.later.map((g) => g.id), ['far']);
      expect(o.past, isEmpty);
    });

    test('a game stays next for 3 hours after kickoff', () {
      final o = GamesOverview([
        game(id: 'playing', at: now.subtract(const Duration(hours: 2))),
        game(id: 'old', at: now.subtract(const Duration(hours: 4))),
      ], now: now);
      expect(o.next?.id, 'playing');
      expect(o.past.map((g) => g.id), ['old']);
    });

    test('settled games are past even if their date is ahead', () {
      final o = GamesOverview([
        game(
          id: 's',
          at: now.add(const Duration(hours: 1)),
          status: GameStatus.settled,
        ),
      ], now: now);
      expect(o.next, isNull);
      expect(o.past.single.id, 's');
    });

    test('past games are newest first, at most 10', () {
      final games = [
        for (var i = 1; i <= 12; i++)
          game(
            id: 'g$i',
            at: now.subtract(Duration(days: i)),
          ),
      ];
      final o = GamesOverview(games, now: now);
      expect(o.past, hasLength(10));
      expect(o.past.first.id, 'g1');
      expect(o.past.last.id, 'g10');
    });

    test('isEmpty when there are no games', () {
      expect(GamesOverview(const [], now: now).isEmpty, isTrue);
    });
  });
}
