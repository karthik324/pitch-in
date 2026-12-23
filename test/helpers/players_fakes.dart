import 'dart:async';

import 'package:pitch_in/features/games/domain/game.dart';
import 'package:pitch_in/features/players/domain/group_player.dart';
import 'package:pitch_in/features/players/domain/player_stats.dart';
import 'package:pitch_in/features/players/domain/players_repository.dart';
import 'package:pitch_in/features/players/domain/results_ratings.dart';

GroupPlayer gp(
  String name, {
  Position? pos,
  int? rating,
  int games = 0,
  Set<String> played = const {},
  String? phone,
  bool organizer = false,
  bool history = false,
  bool removed = false,
}) => GroupPlayer(
  id: name.toLowerCase(),
  name: name,
  position: pos,
  rating: rating,
  gamesPlayed: played.isEmpty ? games : played.length,
  playedGameIds: played,
  phone: phone,
  isOrganizer: organizer,
  hasHistory: history || played.isNotEmpty || games > 0,
  removed: removed,
);

class FakePlayersRepository implements PlayersRepository {
  FakePlayersRepository([List<GroupPlayer>? players]) : players = [...?players];

  final List<GroupPlayer> players;
  List<RatedGame> ratedGames = [];
  List<PastGame> pastGames = [];
  PlayersFailure? failNext;
  bool failFetch = false;
  final ratings = <(String, int?)>[];
  final positions = <(String, Position)>[];
  final edits = <PlayerEdit>[];
  final _edited = StreamController<PlayerEdit>.broadcast();

  /// The organizer's own player id, for [PlayerEdit.isMe].
  String? meId;

  void _maybeFail() {
    final f = failNext;
    if (f != null) {
      failNext = null;
      throw f;
    }
  }

  @override
  Future<List<GroupPlayer>> fetchPlayers(String groupId) async {
    if (failFetch) throw const PlayersFailure(PlayersFailureKind.network);
    return [...players];
  }

  @override
  Future<List<RatedGame>> fetchRatedGames(String groupId) async => [
    ...ratedGames,
  ];

  @override
  Future<List<PastGame>> fetchPastGames(String groupId) async => [...pastGames];

  @override
  Future<void> setRating(String playerId, int? rating) async {
    _maybeFail();
    ratings.add((playerId, rating));
  }

  @override
  Future<void> setPosition(String playerId, Position position) async {
    _maybeFail();
    positions.add((playerId, position));
  }

  @override
  Future<AddedPlayer> addPlayer({
    required String groupId,
    required String name,
    String? phone,
    Position? position,
    int? rating,
  }) async {
    _maybeFail();
    final i = phone == null
        ? -1
        : players.indexWhere((p) => p.removed && p.phone == phone);
    if (i >= 0) {
      players[i] = players[i].copyWith(
        removed: false,
        rating: rating == null ? null : () => rating,
      );
      return (player: players[i], restored: true);
    }
    if (phone != null && players.any((p) => p.phone == phone)) {
      throw const PlayersFailure(PlayersFailureKind.duplicatePhone);
    }
    final p = GroupPlayer(
      id: 'new-${players.length}',
      name: name,
      phone: phone,
      position: position,
      rating: rating,
    );
    players.add(p);
    return (player: p, restored: false);
  }

  final removals = <String>[];
  final restores = <String>[];
  final deletes = <String>[];

  void _setRemoved(String id, bool removed) {
    final i = players.indexWhere((p) => p.id == id);
    if (i >= 0) players[i] = players[i].copyWith(removed: removed);
  }

  @override
  Future<void> removePlayer(String playerId) async {
    _maybeFail();
    removals.add(playerId);
    _setRemoved(playerId, true);
  }

  @override
  Future<void> restorePlayer(String playerId) async {
    _maybeFail();
    restores.add(playerId);
    _setRemoved(playerId, false);
  }

  @override
  Future<void> deletePlayer(String playerId) async {
    _maybeFail();
    final p = players.firstWhere((p) => p.id == playerId);
    // Like the delete policy.
    if (p.hasHistory || p.isOrganizer) {
      throw const PlayersFailure(PlayersFailureKind.unknown);
    }
    deletes.add(playerId);
    players.remove(p);
  }

  @override
  Future<void> updatePlayer(
    String playerId, {
    required String name,
    String? phone,
  }) async {
    _maybeFail();
    if (phone != null &&
        players.any((p) => p.id != playerId && p.phone == phone)) {
      throw const PlayersFailure(PlayersFailureKind.duplicatePhone);
    }
    final i = players.indexWhere((p) => p.id == playerId);
    if (i >= 0) {
      players[i] = players[i].copyWith(name: name, phone: () => phone);
    }
    final e = (
      id: playerId,
      name: name,
      phone: phone,
      isMe: playerId == meId || (i >= 0 && players[i].isOrganizer),
    );
    edits.add(e);
    _edited.add(e);
  }

  @override
  Stream<PlayerEdit> get edited => _edited.stream;
}
