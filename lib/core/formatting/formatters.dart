import 'package:intl/intl.dart';

/// Indian rupees from paise: 160000 → "₹1,600", 1234567 → "₹12,345.67",
/// 10000000 → "₹1,00,000" (Indian digit grouping).
String formatRupees(int paise) {
  final whole = paise % 100 == 0;
  final f = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: whole ? 0 : 2,
  );
  return f.format(paise / 100);
}

/// Kickoff as on the home card:
/// "Today · 7:00 AM", "Tomorrow · 7:00 AM", "Sun · 7:00 AM" (this week),
/// otherwise "Sun 14 Dec · 7:00 AM".
String formatKickoff(DateTime when, {required DateTime now}) {
  final time = DateFormat('h:mm a').format(when);
  final days = _dayDiff(now, when);
  final day = switch (days) {
    0 => 'Today',
    1 => 'Tomorrow',
    > 1 && < 7 => DateFormat('EEE').format(when),
    _ => DateFormat('EEE d MMM').format(when),
  };
  return '$day · $time';
}

/// "Sun 23 Nov" (past games list).
String formatShortDate(DateTime when) => DateFormat('EEE d MMM').format(when);

/// Calendar-day difference, ignoring the time of day.
int _dayDiff(DateTime from, DateTime to) {
  final a = DateTime(from.year, from.month, from.day);
  final b = DateTime(to.year, to.month, to.day);
  return b.difference(a).inHours ~/ 24;
}
