import 'package:intl/intl.dart';

import '../../../core/formatting/formatters.dart';
import '../../games/domain/game.dart';
import '../../games/domain/new_game.dart';

/// Labels for the Group tab (Group.dc.html).
abstract final class GroupCopy {
  static const notSet = 'Not set';

  /// "Sun", "Mon" … for DateTime.monday … DateTime.sunday.
  static String weekday(int day) =>
      DateFormat('EEE').format(DateTime(2026, 1, 4 + day % 7)); // 4 Jan = Sun

  static String time(Kickoff k) =>
      DateFormat('h:mm a').format(DateTime(2026, 1, 1, k.hour, k.minute));

  /// "Sun · 7:00 AM", or whichever half is set.
  static String? kickoff(GroupDefaults d) {
    final parts = [
      if (d.weekday != null) weekday(d.weekday!),
      if (d.kickoff != null) time(d.kickoff!),
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  /// "7v7 · 14 slots".
  static String? format(GroupDefaults d) {
    final n = d.playersPerSide;
    return n == null ? null : '${n}v$n · ${n * 2} slots';
  }

  /// "₹2,800".
  static String? cost(GroupDefaults d) {
    final c = d.costRupees;
    return c == null ? null : formatRupees(c * 100);
  }

  static String? turf(GroupDefaults d) => d.turf;

  /// "16 players · you organize".
  static String groupLine(int players) =>
      '$players ${players == 1 ? 'player' : 'players'} · you organize';

  /// "+919876543210" → "+91 98765 43210"; other numbers as stored.
  static String phone(String phone) {
    final m = RegExp(r'^\+91(\d{5})(\d{5})$').firstMatch(phone);
    return m == null ? phone : '+91 ${m[1]} ${m[2]}';
  }

  /// "Organizer · +91 98765 43210".
  static String meLine(String? phone) =>
      phone == null ? 'Organizer' : 'Organizer · ${GroupCopy.phone(phone)}';

  static String get lateDropout =>
      '${kLateDropoutWindow.inHours} h before kickoff';
}
