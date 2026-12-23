import 'package:equatable/equatable.dart';

import '../../games/domain/game.dart';

/// What the join page shows (database function `get_join_page`). Never
/// contains phone numbers or ratings.
class JoinPageData extends Equatable {
  const JoinPageData({
    required this.game,
    required this.groupName,
    required this.organizerName,
    required this.players,
    required this.me,
  });

  final JoinGame game;
  final String groupName;
  final String? organizerName;

  /// Active players: confirmed in join order, then backups in line order.
  final List<JoinPlayer> players;

  /// The visitor's own entry, found by the phone number remembered on this
  /// device. Null if they haven't joined (or aren't known here).
  final MyEntry? me;

  List<JoinPlayer> get confirmed => [
    for (final p in players)
      if (p.role == ParticipationRole.confirmed) p,
  ];

  List<JoinPlayer> get backups => [
    for (final p in players)
      if (p.role == ParticipationRole.backup) p,
  ]..sort((a, b) => (a.backupOrder ?? 0).compareTo(b.backupOrder ?? 0));

  int get slotsLeft => (game.slots - confirmed.length).clamp(0, game.slots);

  /// A newcomer joins the backups when the slots are full, or when backups
  /// are already waiting (they get any open slot first; see `join_game`).
  bool get joinsAsBackup => slotsLeft == 0 || backups.isNotEmpty;

  @override
  List<Object?> get props => [game, groupName, organizerName, players, me];
}

class JoinGame extends Equatable {
  const JoinGame({
    required this.id,
    required this.turf,
    required this.dateTime,
    required this.slots,
    required this.sharePerPerson,
    required this.status,
    this.lateDropoutHours = kDefaultLateDropoutHours,
  });

  final String id;
  final String turf;
  final DateTime dateTime;
  final int slots;
  final Paise sharePerPerson;
  final GameStatus status;

  /// The group's late-dropout window; 0 = off.
  final int lateDropoutHours;

  int get playersPerSide => slots ~/ 2;

  /// Joining and dropping out stop at kickoff, or once the game is played.
  /// "I've paid" still works afterwards.
  bool isClosed(DateTime now) =>
      status == GameStatus.played ||
      status == GameStatus.settled ||
      !now.isBefore(dateTime);

  /// Dropping out now would be flagged as late (as `drop_out` decides).
  bool wouldBeLateDropout(DateTime now) =>
      lateDropoutHours > 0 &&
      dateTime.difference(now) < Duration(hours: lateDropoutHours);

  @override
  List<Object?> get props => [
    id,
    turf,
    dateTime,
    slots,
    sharePerPerson,
    status,
    lateDropoutHours,
  ];
}

/// Someone on the public list: name and position only.
class JoinPlayer extends Equatable {
  const JoinPlayer({
    required this.participationId,
    required this.name,
    required this.position,
    required this.role,
    this.backupOrder,
  });

  final String participationId;
  final String name;
  final Position? position;
  final ParticipationRole role;
  final int? backupOrder;

  @override
  List<Object?> get props => [
    participationId,
    name,
    position,
    role,
    backupOrder,
  ];
}

class MyEntry extends Equatable {
  const MyEntry({
    required this.participationId,
    required this.name,
    required this.position,
    required this.role,
    required this.state,
    required this.paymentStatus,
    this.backupOrder,
    this.lateDropout = false,
  });

  final String participationId;
  final String name;
  final Position? position;
  final ParticipationRole role;
  final ParticipationState state;
  final PaymentStatus paymentStatus;
  final int? backupOrder;
  final bool lateDropout;

  bool get isActive => state == ParticipationState.active;
  bool get isBackup => role == ParticipationRole.backup;

  /// Owes the share: confirmed and playing, or dropped out with nobody in
  /// their slot. Includes "claimed" (waiting for the organizer).
  bool get owes =>
      paymentStatus == PaymentStatus.unpaid ||
      paymentStatus == PaymentStatus.claimed;

  @override
  List<Object?> get props => [
    participationId,
    name,
    position,
    role,
    state,
    paymentStatus,
    backupOrder,
    lateDropout,
  ];
}
