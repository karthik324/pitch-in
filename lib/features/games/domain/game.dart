import 'package:equatable/equatable.dart';
import 'package:team_balancer/team_balancer.dart';

export 'package:team_balancer/team_balancer.dart' show Position;

enum GameStatus { open, full, teamsMade, played, settled }

enum ParticipationRole { confirmed, backup }

enum ParticipationState { active, dropped, replaced }

enum PaymentStatus { unpaid, claimed, confirmed, notOwed }

/// A dropout this many hours before kickoff is flagged as late (PLAN.md
/// §4.3). Each group picks its own (`groups.late_dropout_hours`, read by
/// `drop_out`); 12 is the default and 0 turns it off.
const kDefaultLateDropoutHours = 12;

/// The choices in Group → Group rules.
const kLateDropoutChoices = [0, 2, 6, 12, 24, 48];

/// Amounts are kept in paise so totals never pick up floating-point errors.
typedef Paise = int;

class Participation extends Equatable {
  const Participation({
    required this.id,
    required this.playerId,
    required this.role,
    required this.state,
    required this.paymentStatus,
    this.name,
    this.position,
    this.phone,
    this.isOrganizer = false,
    this.joinedAt,
    this.backupOrder,
    this.droppedAt,
    this.lateDropout = false,
    this.replacedBy,
    this.replacedByName,
  });

  final String id;
  final String playerId;
  final ParticipationRole role;
  final ParticipationState state;
  final PaymentStatus paymentStatus;

  // Details, loaded on the game details screen (null on the home screen).
  final String? name;
  final Position? position;

  /// Organizer-only (RLS). Null for players added without a number.
  final String? phone;

  /// The group's organizer (has a login), shown as "Organizer".
  final bool isOrganizer;
  final DateTime? joinedAt;

  /// 1, 2, 3… place in the backup line.
  final int? backupOrder;
  final DateTime? droppedAt;

  /// Dropped within the group's late-dropout window (a flag only; PLAN.md
  /// §4.3).
  final bool lateDropout;

  /// Player id / name of whoever took this slot after a dropout.
  final String? replacedBy;
  final String? replacedByName;

  bool get isActive => state == ParticipationState.active;

  @override
  List<Object?> get props => [
    id,
    playerId,
    role,
    state,
    paymentStatus,
    name,
    position,
    phone,
    isOrganizer,
    joinedAt,
    backupOrder,
    droppedAt,
    lateDropout,
    replacedBy,
    replacedByName,
  ];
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
    this.hasTeams = false,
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

  /// Teams were saved for this game. Only then does a result change
  /// results-based ratings (PLAN.md §6). Loaded by game details only.
  final bool hasTeams;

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
    hasTeams,
  ];
}
