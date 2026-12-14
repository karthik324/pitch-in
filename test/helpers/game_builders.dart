import 'package:pitch_in/features/games/domain/game.dart';

var _seq = 0;

Participation part({
  ParticipationRole role = ParticipationRole.confirmed,
  ParticipationState state = ParticipationState.active,
  PaymentStatus pay = PaymentStatus.unpaid,
  String? id,
  String? name,
  Position? position,
  String? phone,
  bool organizer = false,
  int? backupOrder,
  DateTime? droppedAt,
  bool late = false,
  String? replacedBy,
  String? replacedByName,
}) {
  _seq++;
  return Participation(
    id: id ?? 'p$_seq',
    playerId: id == null ? 'pl$_seq' : 'pl-$id',
    role: role,
    state: state,
    paymentStatus: pay,
    name: name,
    position: position,
    phone: phone,
    isOrganizer: organizer,
    joinedAt: DateTime(2026, 12, 1).add(Duration(minutes: _seq)),
    backupOrder: backupOrder,
    droppedAt: droppedAt,
    lateDropout: late,
    replacedBy: replacedBy,
    replacedByName: replacedByName,
  );
}

/// A 14-slot game at ₹2,800 (₹200 each) unless told otherwise.
Game game({
  String id = 'g1',
  required DateTime at,
  String turf = 'Kickers Arena',
  int slots = 14,
  int totalCost = 280000,
  GameStatus status = GameStatus.open,
  List<Participation> people = const [],
  GameResult? result,
  bool hasTeams = false,
}) => Game(
  id: id,
  turf: turf,
  dateTime: at,
  totalCost: totalCost,
  slots: slots,
  // Whole rupees, rounded up, like the database.
  sharePerPerson: ((totalCost / 100) / slots).ceil() * 100,
  status: status,
  participations: people,
  result: result,
  hasTeams: hasTeams,
);

/// The mockup's next game: 12 of 14 in, 2 backups, 8 paid, 4 unpaid.
List<Participation> mockupPeople() => [
  for (var i = 0; i < 8; i++) part(pay: PaymentStatus.confirmed),
  for (var i = 0; i < 3; i++) part(),
  part(pay: PaymentStatus.claimed),
  part(role: ParticipationRole.backup, pay: PaymentStatus.notOwed),
  part(role: ParticipationRole.backup, pay: PaymentStatus.notOwed),
];
