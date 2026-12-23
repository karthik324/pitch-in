import 'dart:async';
import 'dart:typed_data';

import 'package:pitch_in/core/sharing/clipboard_service.dart';
import 'package:pitch_in/core/sharing/link_launcher.dart';
import 'package:pitch_in/core/sharing/share_service.dart';
import 'package:pitch_in/features/auth/domain/auth_failure.dart';
import 'package:pitch_in/features/auth/domain/auth_repository.dart';
import 'package:pitch_in/features/auth/domain/organizer_repository.dart';
import 'package:pitch_in/features/games/domain/game.dart';
import 'package:pitch_in/features/games/domain/game_details_repository.dart';
import 'package:pitch_in/features/games/domain/games_repository.dart';
import 'package:pitch_in/features/games/domain/new_game.dart';
import 'package:pitch_in/features/group/domain/group_repository.dart';
import 'package:pitch_in/features/group/domain/group_settings.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({String? initialUserId}) : _userId = initialUserId;

  String? _userId;
  final _changes = StreamController<String?>.broadcast();

  /// What the next signInWithGoogle() does: throw this, or sign in as
  /// [signInAs] when null.
  AuthFailure? nextFailure;
  String signInAs = 'organizer-1';
  String? googleName = 'Karthik Dileep';
  String? googleEmail = 'organizer@example.com';
  int signInCalls = 0;
  Completer<void>? signInGate;

  void emitUser(String? id) {
    _userId = id;
    _changes.add(id);
  }

  /// Current value first, then changes. Subscribes to changes immediately
  /// (like Supabase's replaying stream) so no event is missed.
  @override
  Stream<String?> get userIdChanges {
    StreamSubscription<String?>? sub;
    late final StreamController<String?> out;
    out = StreamController<String?>(
      onListen: () {
        out.add(_userId);
        sub = _changes.stream.listen(out.add);
      },
      onCancel: () => sub?.cancel(),
    );
    return out.stream;
  }

  @override
  OrganizerAccount? get currentUser => _userId == null
      ? null
      : OrganizerAccount(id: _userId!, email: googleEmail, name: googleName);

  @override
  Future<void> signInWithGoogle() async {
    signInCalls++;
    if (signInGate != null) await signInGate!.future;
    final failure = nextFailure;
    if (failure != null) throw failure;
    emitUser(signInAs);
  }

  @override
  Future<void> signOut() async => emitUser(null);

  /// Thrown by the next deleteAccount(); otherwise it signs out.
  AuthFailure? deleteFailure;
  Completer<void>? deleteGate;

  /// Holds deleteAccount() after it signs out, like the real one, which
  /// still disconnects Google while the router moves to sign-in.
  Completer<void>? afterSignOutGate;
  int deleteCalls = 0;

  @override
  Future<void> deleteAccount() async {
    deleteCalls++;
    if (deleteGate != null) await deleteGate!.future;
    final failure = deleteFailure;
    if (failure != null) {
      deleteFailure = null;
      throw failure;
    }
    emitUser(null);
    if (afterSignOutGate != null) await afterSignOutGate!.future;
  }
}

class FakeOrganizerRepository implements OrganizerRepository {
  FakeOrganizerRepository({this.hasGroupResult = true});

  bool hasGroupResult;
  Object? error;

  /// Thrown by the next createGroup(). With [createsDespiteFailure], the
  /// group is created anyway (connection dropped after the server committed).
  SetupFailure? createFailure;
  bool createsDespiteFailure = false;
  Completer<void>? createGate;
  final createCalls = <({String groupName, String name, String phone})>[];

  @override
  Future<bool> hasGroup() async {
    if (error != null) throw error!;
    return hasGroupResult;
  }

  @override
  Future<String> createGroup({
    required String groupName,
    required String name,
    required String phone,
  }) async {
    createCalls.add((groupName: groupName, name: name, phone: phone));
    if (createGate != null) await createGate!.future;
    final failure = createFailure;
    if (failure != null) {
      if (createsDespiteFailure) hasGroupResult = true;
      throw failure;
    }
    hasGroupResult = true;
    return 'group-1';
  }
}

class FakeGroupRepository implements GroupRepository {
  FakeGroupRepository({
    this.group = const CurrentGroup(
      id: 'group-1',
      name: 'Sunday Ballers',
      organizerName: 'Karthik Dileep',
    ),
  });

  CurrentGroup group;
  Object? error;

  GroupSettings? settings;
  Object? settingsError;

  /// Thrown by [rename] and [saveDefaults] when set.
  GroupFailure? saveFailure;
  final renames = <String>[];
  final savedDefaults = <GroupDefaults>[];
  final _renamed =
      StreamController<({String groupId, String name})>.broadcast();

  @override
  Future<CurrentGroup> currentGroup() async {
    if (error != null) throw error!;
    return group;
  }

  @override
  Future<GroupSettings> fetchSettings(String groupId) async {
    if (settingsError != null) throw settingsError!;
    return settings ??
        GroupSettings(id: groupId, name: group.name, playerCount: 0);
  }

  @override
  Future<void> rename(String groupId, String name) async {
    renames.add(name);
    if (saveFailure != null) throw saveFailure!;
    group = group.copyWith(name: name);
    _renamed.add((groupId: groupId, name: name));
  }

  @override
  Future<void> saveDefaults(String groupId, GroupDefaults defaults) async {
    savedDefaults.add(defaults);
    if (saveFailure != null) throw saveFailure!;
  }

  final savedLateDropout = <int>[];

  @override
  Future<void> saveLateDropout(String groupId, int hours) async {
    savedLateDropout.add(hours);
    if (saveFailure != null) throw saveFailure!;
  }

  @override
  Stream<({String groupId, String name})> get renamed => _renamed.stream;
}

class FakeGamesRepository implements GamesRepository {
  FakeGamesRepository([List<Game>? games]) : games = games ?? [];

  List<Game> games;
  Object? error;
  int fetchCount = 0;
  final _changes = StreamController<void>.broadcast();

  /// Simulates a realtime change (e.g. a player joins).
  void emitChange() => _changes.add(null);

  @override
  Future<List<Game>> fetchGames(String groupId) async {
    fetchCount++;
    if (error != null) throw error!;
    return games;
  }

  @override
  Stream<void> changes(String groupId) => _changes.stream;

  GroupDefaults defaults = const GroupDefaults();
  Object? prefillError;
  CreateGameFailure? createFailure;

  /// The server saves the game but the reply is lost.
  bool createsDespiteFailure = false;
  final createIds = <String>[];
  final created = <Game>[];

  @override
  Future<(GroupDefaults, Game?)> prefillData(String groupId) async {
    if (prefillError != null) throw prefillError!;
    final sorted = [...games]..sort((a, b) => b.dateTime.compareTo(a.dateTime));
    return (defaults, sorted.isEmpty ? null : sorted.first);
  }

  @override
  Future<Game> createGame({
    required String id,
    required String groupId,
    required String turf,
    required DateTime kickoff,
    required int totalCostRupees,
    required int slots,
  }) async {
    createIds.add(id);
    final existing = created.where((g) => g.id == id);
    if (existing.isNotEmpty) return existing.first; // idempotent by id
    final game = Game(
      id: id,
      turf: turf,
      dateTime: kickoff,
      totalCost: totalCostRupees * 100,
      slots: slots,
      sharePerPerson:
          shareRupees(totalRupees: totalCostRupees, slots: slots) * 100,
      status: GameStatus.open,
    );
    final failure = createFailure;
    if (failure != null) {
      if (createsDespiteFailure) {
        created.add(game);
        games = [...games, game];
      }
      createFailure = null; // next attempt goes through
      throw failure;
    }
    created.add(game);
    games = [...games, game];
    emitChange();
    return game;
  }
}

class FakeClipboardService implements ClipboardService {
  final copied = <String>[];

  @override
  Future<void> copyText(String text) async => copied.add(text);
}

class FakeShareService implements ShareService {
  final shared = <String>[];

  final images = <String>[];

  @override
  Future<void> shareText(String text) async => shared.add(text);

  @override
  Future<void> shareImage(Uint8List png, {required String fileName}) async =>
      images.add(fileName);
}

class FakeLinkLauncher implements LinkLauncher {
  final opened = <({String phone, String? text})>[];

  @override
  Future<bool> openWhatsApp({required String phone, String? text}) async {
    opened.add((phone: phone, text: text));
    return true;
  }

  final urls = <Uri>[];

  @override
  Future<bool> openUrl(Uri url) async {
    urls.add(url);
    return true;
  }
}

/// In-memory game that applies the same rules as the database functions
/// (swap_in_backup, drop_out).
class FakeGameDetailsRepository implements GameDetailsRepository {
  FakeGameDetailsRepository([this.game]);

  Game? game;
  Object? error;
  Object? writeError;
  DateTime now = DateTime(2026, 12, 10, 18);
  final _changes = StreamController<void>.broadcast();

  void emitChange() => _changes.add(null);

  List<Participation> get _ps => game!.participations;

  void _replace(Participation old, Participation updated) {
    game = Game(
      id: game!.id,
      turf: game!.turf,
      dateTime: game!.dateTime,
      totalCost: game!.totalCost,
      slots: game!.slots,
      sharePerPerson: game!.sharePerPerson,
      status: game!.status,
      result: game!.result,
      hasTeams: game!.hasTeams,
      participations: [for (final p in _ps) p.id == old.id ? updated : p],
    );
  }

  void _setResult(GameResult? result, GameStatus status) {
    final g = game!;
    game = Game(
      id: g.id,
      turf: g.turf,
      dateTime: g.dateTime,
      totalCost: g.totalCost,
      slots: g.slots,
      sharePerPerson: g.sharePerPerson,
      status: status,
      result: result,
      hasTeams: g.hasTeams,
      participations: g.participations,
    );
  }

  final results = <(int, int)?>[];

  @override
  Future<void> saveResult(
    String gameId, {
    required int blue,
    required int white,
  }) async {
    if (writeError != null) throw writeError!;
    results.add((blue, white));
    _setResult(
      GameResult(scoreA: blue, scoreB: white),
      game!.status == GameStatus.settled
          ? GameStatus.settled
          : GameStatus.played,
    );
  }

  @override
  Future<void> removeResult(String gameId) async {
    if (writeError != null) throw writeError!;
    results.add(null);
    _setResult(
      null,
      game!.status == GameStatus.played
          ? (game!.hasTeams ? GameStatus.teamsMade : GameStatus.open)
          : game!.status,
    );
  }

  Participation _copy(
    Participation p, {
    ParticipationRole? role,
    ParticipationState? state,
    PaymentStatus? pay,
    int? Function()? backupOrder,
    DateTime? droppedAt,
    bool? late,
    String? replacedBy,
    String? replacedByName,
  }) => Participation(
    id: p.id,
    playerId: p.playerId,
    role: role ?? p.role,
    state: state ?? p.state,
    paymentStatus: pay ?? p.paymentStatus,
    name: p.name,
    position: p.position,
    phone: p.phone,
    isOrganizer: p.isOrganizer,
    joinedAt: p.joinedAt,
    backupOrder: backupOrder != null ? backupOrder() : p.backupOrder,
    droppedAt: droppedAt ?? p.droppedAt,
    lateDropout: late ?? p.lateDropout,
    replacedBy: replacedBy ?? p.replacedBy,
    replacedByName: replacedByName ?? p.replacedByName,
  );

  @override
  Future<Game?> fetchGame(String gameId) async {
    if (error != null) throw error!;
    return game;
  }

  @override
  Stream<void> changes(String gameId) => _changes.stream;

  @override
  Future<void> setPaymentStatus(String id, PaymentStatus status) async {
    if (writeError != null) throw writeError!;
    final p = _ps.firstWhere((x) => x.id == id);
    _replace(p, _copy(p, pay: status));
  }

  @override
  Future<void> swapIn({
    required String droppedId,
    required String backupId,
  }) async {
    if (writeError != null) throw writeError!;
    final dropped = _ps.firstWhere((x) => x.id == droppedId);
    final backup = _ps.firstWhere((x) => x.id == backupId);
    _replace(
      backup,
      _copy(
        backup,
        role: ParticipationRole.confirmed,
        backupOrder: () => null,
        pay: PaymentStatus.unpaid,
      ),
    );
    _replace(
      dropped,
      _copy(
        dropped,
        state: ParticipationState.replaced,
        replacedBy: backup.playerId,
        replacedByName: backup.name,
        pay: dropped.paymentStatus == PaymentStatus.confirmed
            ? PaymentStatus.confirmed
            : PaymentStatus.notOwed,
      ),
    );
  }

  @override
  Future<void> dropOut({required String gameId, required String phone}) async {
    if (writeError != null) throw writeError!;
    final p = _ps.firstWhere((x) => x.phone == phone && x.isActive);
    if (p.role == ParticipationRole.backup) {
      _replace(
        p,
        _copy(
          p,
          state: ParticipationState.dropped,
          droppedAt: now,
          pay: PaymentStatus.notOwed,
        ),
      );
      return;
    }
    final late = now.isAfter(
      game!.dateTime.subtract(const Duration(hours: 12)),
    );
    _replace(
      p,
      _copy(p, state: ParticipationState.dropped, droppedAt: now, late: late),
    );
    final backups = _ps
        .where((x) => x.role == ParticipationRole.backup && x.isActive)
        .toList();
    if (backups.length == 1) {
      await swapIn(droppedId: p.id, backupId: backups.single.id);
    }
  }
}
