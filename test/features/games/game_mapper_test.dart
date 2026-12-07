import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_in/features/games/data/game_mapper.dart';
import 'package:pitch_in/features/games/domain/game.dart';
import 'package:pitch_in/features/games/domain/new_game.dart';

void main() {
  final row = {
    'id': 'g1',
    'turf': 'Kickers Arena',
    'date_time': '2026-12-13T01:30:00+00:00',
    'total_cost': 2400,
    'slots': 14,
    'share_per_person': 171.43,
    'status': 'teams_made',
    'participations': [
      {
        'id': 'p1',
        'player_id': 'pl1',
        'role': 'backup',
        'state': 'replaced',
        'payment_status': 'not_owed',
      },
    ],
    'results': {'score_a': 5, 'score_b': 4},
  };

  test('maps a Supabase row', () {
    final g = GameMapper.fromRow(row);
    expect(g.totalCost, 240000);
    expect(g.sharePerPerson, 17143);
    expect(g.status, GameStatus.teamsMade);
    expect(g.dateTime.isUtc, isFalse);
    expect(g.dateTime.toUtc(), DateTime.utc(2026, 12, 13, 1, 30));
    final p = g.participations.single;
    expect(p.role, ParticipationRole.backup);
    expect(p.state, ParticipationState.replaced);
    expect(p.paymentStatus, PaymentStatus.notOwed);
    expect(g.result, const GameResult(scoreA: 5, scoreB: 4));
  });

  test('handles no result, results as a list, and string numerics', () {
    expect(GameMapper.fromRow({...row, 'results': null}).result, isNull);
    expect(
      GameMapper.fromRow({
        ...row,
        'results': [
          {'score_a': 1, 'score_b': 2},
        ],
      }).result,
      const GameResult(scoreA: 1, scoreB: 2),
    );
    expect(GameMapper.toPaise('171.43'), 17143);
  });

  test('maps group defaults; Sunday is 0 in the database', () {
    final d = GameMapper.defaultsFromRow({
      'default_turf': ' Kickers ',
      'default_kickoff_day': 0,
      'default_kickoff_time': '07:30:00',
      'default_players_per_side': 7,
      'default_cost': 2800,
    });
    expect(d.turf, 'Kickers');
    expect(d.weekday, DateTime.sunday);
    expect(d.kickoff, const Kickoff(7, 30));
    expect(d.playersPerSide, 7);
    expect(d.costRupees, 2800);
    expect(GameMapper.defaultsFromRow({}).isEmpty, isTrue);
    expect(
      GameMapper.defaultsFromRow({'default_kickoff_day': 6}).weekday,
      DateTime.saturday,
    );
  });
}
