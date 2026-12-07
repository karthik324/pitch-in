import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_in/core/formatting/formatters.dart';

void main() {
  test('rupees use Indian grouping and drop .00', () {
    expect(formatRupees(20000), '₹200');
    expect(formatRupees(160000), '₹1,600');
    expect(formatRupees(17143), '₹171.43');
    expect(formatRupees(10000000), '₹1,00,000');
    expect(formatRupees(0), '₹0');
  });

  group('kickoff', () {
    final now = DateTime(2026, 12, 10, 18); // Thursday

    test('today and tomorrow by name', () {
      expect(
        formatKickoff(DateTime(2026, 12, 10, 21), now: now),
        'Today · 9:00 PM',
      );
      expect(
        formatKickoff(DateTime(2026, 12, 11, 7), now: now),
        'Tomorrow · 7:00 AM',
      );
    });

    test('weekday within the week, full date beyond', () {
      expect(
        formatKickoff(DateTime(2026, 12, 13, 7), now: now),
        'Sun · 7:00 AM',
      );
      expect(
        formatKickoff(DateTime(2026, 12, 20, 7), now: now),
        'Sun 20 Dec · 7:00 AM',
      );
    });

    test('past dates show the full date', () {
      expect(
        formatKickoff(DateTime(2026, 11, 23, 7), now: now),
        'Mon 23 Nov · 7:00 AM',
      );
    });
  });

  test('short date for past games', () {
    expect(formatShortDate(DateTime(2026, 11, 23, 7)), 'Mon 23 Nov');
  });
}
