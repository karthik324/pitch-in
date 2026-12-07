import 'package:equatable/equatable.dart';

enum GameStatus { open, full, teamsMade, played, settled }

enum ParticipationRole { confirmed, backup }

enum ParticipationState { active, dropped, replaced }

enum PaymentStatus { unpaid, claimed, confirmed, notOwed }

/// Amounts are kept in paise so totals never pick up floating-point errors.
typedef Paise = int;

class Participation extends Equatable {
  const Participation({
    required this.id,
    required this.playerId,
    required this.role,
    required this.state,
    required this.paymentStatus,
  });

  final String id;
  final String playerId;
  final ParticipationRole role;
  final ParticipationState state;
  final PaymentStatus paymentStatus;

  @override
  List<Object?> get props => [id, playerId, role, state, paymentStatus];
}

class GameResult extends Equatable {
  const GameResult({required this.scoreA, required this.scoreB});

  /// Team A is Blue, team B is White (Teams / Lineup designs).
  final int scoreA;
  final int scoreB;

  @override
  List<Object?> get props => [scoreA, scoreB];
}

class Game extends Equatable {
  const Game({
    required this.id,
    required this.turf,
    required this.dateTime,
    required this.totalCost,
    required this.slots,
    required this.sharePerPerson,
    required this.status,
    this.participations = const [],
    this.result,
  });

  final String id;
  final String turf;

  /// Kickoff, in local time.
  final DateTime dateTime;
  final Paise totalCost;
  final int slots;

  /// Fixed when the game is created: total cost ÷ slots (PLAN.md §4.1).
  final Paise sharePerPerson;
  final GameStatus status;
  final List<Participation> participations;
  final GameResult? result;

  /// 14 slots → 7 (shown as "7-a-side").
  int get playersPerSide => slots ~/ 2;

  @override
  List<Object?> get props => [
    id,
    turf,
    dateTime,
    totalCost,
    slots,
    sharePerPerson,
    status,
    participations,
    result,
  ];
}
