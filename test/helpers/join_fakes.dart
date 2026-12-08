import 'dart:async';

import 'package:pitch_in/features/games/domain/game.dart';
import 'package:pitch_in/features/join/domain/device_identity.dart';
import 'package:pitch_in/features/join/domain/join_page_data.dart';
import 'package:pitch_in/features/join/domain/join_repository.dart';

const kGameId = '7f3b6c1e-2d4a-4b8e-9c1f-0a1b2c3d4e5f';

/// One row on the fake server.
class FakeEntry {
  FakeEntry({
    required this.id,
    required this.name,
    required this.phone,
    required this.position,
    this.role = ParticipationRole.confirmed,
    this.state = ParticipationState.active,
    PaymentStatus? pay,
    this.backupOrder,
  }) : pay =
           pay ??
           (role == ParticipationRole.confirmed
               ? PaymentStatus.unpaid
               : PaymentStatus.notOwed);

  final String id;
  final String name;
  final String phone;
  Position position;
  ParticipationRole role;
  ParticipationState state;
  PaymentStatus pay;
  int? backupOrder;
}

/// An in-memory server with the same slot / backup / payment rules as the
/// database functions (join_game, drop_out, claim_payment), simplified.
class FakeJoinRepository implements JoinRepository {
  FakeJoinRepository({
    DateTime? kickoff,
    this.slots = 16,
    this.status = GameStatus.open,
    this.organizerName = 'Karthik',
    List<FakeEntry>? entries,
  }) : kickoff = kickoff ?? DateTime(2026, 12, 12, 20),
       entries = entries ?? [];

  DateTime kickoff;
  int slots;
  GameStatus status;
  String? organizerName;
  final List<FakeEntry> entries;
  bool exists = true;

  /// Makes the next call (any method) throw this.
  JoinFailure? failNext;

  final fetchedWith = <String?>[];
  final calls = <String>[];
  final _changes = StreamController<void>.broadcast();

  void pushChange() => _changes.add(null);

  void _maybeFail() {
    final f = failNext;
    if (f != null) {
      failNext = null;
      throw f;
    }
  }

  List<FakeEntry> get _active =>
      entries.where((e) => e.state == ParticipationState.active).toList();

  @override
  Future<JoinPageData?> fetch(String gameId, {String? phone}) async {
    fetchedWith.add(phone);
    _maybeFail();
    if (!exists) return null;
    final mine = entries.where((e) => e.phone == phone).firstOrNull;
    return JoinPageData(
      game: JoinGame(
        id: gameId,
        turf: 'Machaxi',
        dateTime: kickoff,
        slots: slots,
        sharePerPerson: 18800,
        status: status,
      ),
      groupName: 'Sunday Ballers',
      organizerName: organizerName,
      players: [
        for (final e in _active)
          JoinPlayer(
            participationId: e.id,
            name: e.name,
            position: e.position,
            role: e.role,
            backupOrder: e.backupOrder,
          ),
      ],
      me: mine == null
          ? null
          : MyEntry(
              participationId: mine.id,
              name: mine.name,
              position: mine.position,
              role: mine.role,
              state: mine.state,
              paymentStatus: mine.pay,
              backupOrder: mine.backupOrder,
            ),
    );
  }

  @override
  Stream<void> changes(String gameId) => _changes.stream;

  @override
  Future<void> join({
    required String gameId,
    required String name,
    required String phone,
    required Position position,
  }) async {
    calls.add('join $name $phone ${position.code}');
    _maybeFail();
    final existing = entries.where((e) => e.phone == phone).firstOrNull;
    if (existing != null && existing.state == ParticipationState.active) {
      existing.position = position;
      return;
    }
    final confirmed = _active
        .where((e) => e.role == ParticipationRole.confirmed)
        .length;
    final backups = _active.where((e) => e.role == ParticipationRole.backup);
    final asConfirmed = confirmed < slots && backups.isEmpty;
    final order = asConfirmed
        ? null
        : entries
                  .map((e) => e.backupOrder ?? 0)
                  .fold(0, (a, b) => a > b ? a : b) +
              1;
    if (existing != null) entries.remove(existing);
    entries.add(
      FakeEntry(
        id: 'p${entries.length + 1}',
        name: existing?.name ?? name,
        phone: phone,
        position: position,
        role: asConfirmed
            ? ParticipationRole.confirmed
            : ParticipationRole.backup,
        backupOrder: order,
      ),
    );
  }

  @override
  Future<void> dropOut({required String gameId, required String phone}) async {
    calls.add('dropOut $phone');
    _maybeFail();
    final me = _active.firstWhere((e) => e.phone == phone);
    me.state = ParticipationState.dropped;
    if (me.role == ParticipationRole.backup) {
      me.pay = PaymentStatus.notOwed;
      return;
    }
    final backups = _active
        .where((e) => e.role == ParticipationRole.backup)
        .toList();
    if (backups.length == 1) {
      backups.single
        ..role = ParticipationRole.confirmed
        ..backupOrder = null
        ..pay = PaymentStatus.unpaid;
      me
        ..state = ParticipationState.replaced
        ..pay = PaymentStatus.notOwed;
    }
  }

  @override
  Future<void> claimPayment({
    required String gameId,
    required String phone,
  }) async {
    calls.add('claim $phone');
    _maybeFail();
    final me = entries.firstWhere((e) => e.phone == phone);
    if (me.pay == PaymentStatus.unpaid) me.pay = PaymentStatus.claimed;
  }
}

class FakeDeviceIdentity implements DeviceIdentity {
  FakeDeviceIdentity([this.saved]);

  SavedPlayer? saved;

  @override
  Future<SavedPlayer?> load() async => saved;

  @override
  Future<void> save(SavedPlayer player) async => saved = player;

  @override
  Future<void> clear() async => saved = null;
}

/// [n] confirmed players named P1…Pn.
List<FakeEntry> players(int n, {int from = 1}) => [
  for (var i = from; i < from + n; i++)
    FakeEntry(
      id: 'x$i',
      name: 'P$i',
      phone: '+9190000000${i.toString().padLeft(2, '0')}',
      position: Position.mid,
    ),
];
