import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_in/features/games/domain/new_game.dart';

import '../../helpers/game_builders.dart';

void main() {
  group('shareRupees (whole rupees, rounded up)', () {
    test('exact and rounded', () {
      expect(shareRupees(totalRupees: 2800, slots: 14), 200);
      expect(shareRupees(totalRupees: 2800, slots: 12), 234);
      expect(shareRupees(totalRupees: 2800, slots: 22), 128);
      expect(shareRupees(totalRupees: 1, slots: 10), 1);
    });
  });

  group('NewGameForm', () {
    final now = DateTime(2026, 12, 10, 18);
    final valid = NewGameForm(
      turf: 'Kickers',
      date: DateTime(2026, 12, 13),
      time: const Kickoff(7, 0),
      costRupees: 2800,
    );

    test('a complete form is valid; slots are 2 × players per side', () {
      expect(valid.isValid(now), isTrue);
      expect(valid.slots, 14);
      expect(valid.copyWith(playersPerSide: 11).slots, 22);
      expect(valid.kickoff, DateTime(2026, 12, 13, 7));
      expect(valid.share, 200);
    });

    test('blank fields have errors', () {
      const f = NewGameForm();
      expect(f.turfError, isNotNull);
      expect(f.dateError, isNotNull);
      expect(f.timeError, isNotNull);
      expect(f.costError, isNotNull);
      expect(f.share, isNull);
      expect(f.isValid(now), isFalse);
    });

    test('kickoff must be in the future', () {
      final past = valid.copyWith(
        date: DateTime(2026, 12, 10),
        time: const Kickoff(17, 0),
      );
      expect(past.kickoffError(now), isNotNull);
      expect(past.isValid(now), isFalse);
      expect(valid.kickoffError(now), isNull);
    });

    test('limits', () {
      expect(valid.copyWith(turf: 'x' * 81).turfError, isNotNull);
      expect(valid.copyWith(costRupees: () => 0).costError, isNotNull);
      expect(
        valid.copyWith(costRupees: () => kMaxCostRupees + 1).costError,
        isNotNull,
      );
    });
  });

  group('nextOccurrence', () {
    final thu6pm = DateTime(2026, 12, 10, 18); // Thursday

    test('later this week', () {
      expect(
        nextOccurrence(DateTime.sunday, const Kickoff(7, 0), thu6pm),
        DateTime(2026, 12, 13),
      );
    });

    test('today if the kickoff is still ahead, else next week', () {
      expect(
        nextOccurrence(DateTime.thursday, const Kickoff(20, 0), thu6pm),
        DateTime(2026, 12, 10),
      );
      expect(
        nextOccurrence(DateTime.thursday, const Kickoff(7, 0), thu6pm),
        DateTime(2026, 12, 17),
      );
    });
  });

  group('prefillNewGame', () {
    final now = DateTime(2026, 12, 10, 18);

    test('no defaults and no last game: blank 7v7', () {
      final f = prefillNewGame(
        defaults: const GroupDefaults(),
        lastGame: null,
        now: now,
      );
      expect(f, const NewGameForm());
      expect(f.playersPerSide, 7);
    });

    test('copies the last game, on the same weekday next', () {
      final last = game(
        at: DateTime(2026, 12, 6, 7, 30), // a Sunday
        turf: 'Kickers',
        slots: 16,
        totalCost: 320000,
      );
      final f = prefillNewGame(
        defaults: const GroupDefaults(),
        lastGame: last,
        now: now,
      );
      expect(f.turf, 'Kickers');
      expect(f.playersPerSide, 8);
      expect(f.costRupees, 3200);
      expect(f.time, const Kickoff(7, 30));
      expect(f.date, DateTime(2026, 12, 13));
    });

    test('group defaults win over the last game', () {
      final last = game(at: DateTime(2026, 12, 6, 7), turf: 'Old turf');
      final f = prefillNewGame(
        defaults: const GroupDefaults(
          turf: 'Usual turf',
          weekday: DateTime.saturday,
          kickoff: Kickoff(18, 0),
          playersPerSide: 6,
          costRupees: 2400,
        ),
        lastGame: last,
        now: now,
      );
      expect(f.turf, 'Usual turf');
      expect(f.playersPerSide, 6);
      expect(f.costRupees, 2400);
      expect(f.time, const Kickoff(18, 0));
      expect(f.date, DateTime(2026, 12, 12));
    });

    test('an unsupported format falls back to 7v7', () {
      final f = prefillNewGame(
        defaults: const GroupDefaults(playersPerSide: 3),
        lastGame: null,
        now: now,
      );
      expect(f.playersPerSide, 7);
    });
  });
}
