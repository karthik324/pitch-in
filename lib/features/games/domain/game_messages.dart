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
}
