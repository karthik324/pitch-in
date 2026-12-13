import '../../../core/formatting/formatters.dart';
import 'game.dart';

/// Ready-to-post WhatsApp messages (PLAN.md §4.6). The organizer copies or
/// shares them; there's no WhatsApp API.
abstract final class GameMessages {
  /// Game announcement: time, turf, share per person, join link.
  static String announcement(
    Game game, {
    required Uri joinLink,
    required DateTime now,
  }) {
    final kickoff = formatKickoff(game.dateTime, now: now);
    return [
      '⚽ ${game.playersPerSide}-a-side · $kickoff',
      '📍 ${game.turf}',
      '💰 ${formatRupees(game.sharePerPerson)} each',
      '',
      'Tap to join, no app needed:',
      '$joinLink',
    ].join('\n');
  }

  /// Payment reminder (PLAN.md §4.4): who still has to pay, and how much.
  /// Names are plain text: `@Name` doesn't become a real WhatsApp mention.
  static String paymentReminder(
    Game game, {
    required List<String> names,
    required Uri? joinLink,
    required DateTime now,
  }) {
    final kickoff = formatKickoff(game.dateTime, now: now);
    return [
      '💰 Payment reminder · $kickoff at ${game.turf}',
      '${formatRupees(game.sharePerPerson)} each. Still to pay:',
      for (final n in names) '• $n',
      if (joinLink != null) ...[
        '',
        'Paid already? Tap "I\'ve paid" on the join link: $joinLink',
      ],
    ].join('\n');
  }

  /// To the backup who just got a slot (PLAN.md §4.3, "Notify backup").
  static String youreIn(Game game, {required DateTime now}) {
    final kickoff = formatKickoff(game.dateTime, now: now);
    return "You're in for $kickoff at ${game.turf}! ⚽ "
        'Share is ${formatRupees(game.sharePerPerson)}.';
  }

  /// For the group chat after a swap (PLAN.md §4.6).
  static String backupIn({required String dropped, required String joined}) =>
      '🔁 $dropped dropped out, $joined is in from the backups.';

  /// Text version of the lineup (PLAN.md §4.6). Names and positions only,
  /// never ratings.
  static String teams({
    required DateTime kickoff,
    required String turf,
    required List<(String name, Position? position)> blue,
    required List<(String name, Position? position)> white,
    List<String> backups = const [],
    required DateTime now,
  }) {
    String line((String, Position?) p) =>
        p.$2 == null ? '• ${p.$1}' : '• ${p.$1} (${p.$2!.code})';
    return [
      '⚽ Teams · ${formatKickoff(kickoff, now: now)} · $turf',
      '',
      '🔵 Team Blue',
      ...blue.map(line),
      '',
      '⚪ Team White',
      ...white.map(line),
      if (backups.isNotEmpty) ...['', 'Backups: ${backups.join(', ')}'],
    ].join('\n');
  }
}
