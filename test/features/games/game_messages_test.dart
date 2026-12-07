import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_in/features/games/domain/game_messages.dart';

import '../../helpers/game_builders.dart';

void main() {
  test('announcement has time, turf, share and the join link', () {
    final msg = GameMessages.announcement(
      game(id: 'abc', at: DateTime(2026, 12, 13, 7)),
      joinLink: Uri.parse('https://pitchin.app/join/abc'),
      now: DateTime(2026, 12, 10, 18),
    );
    expect(
      msg,
      '⚽ 7-a-side · Sun · 7:00 AM\n'
      '📍 Kickers Arena\n'
      '💰 ₹200 each\n'
      '\n'
      'Tap to join, no app needed:\n'
      'https://pitchin.app/join/abc',
    );
  });
}
