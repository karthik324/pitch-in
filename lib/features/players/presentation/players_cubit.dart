import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../games/domain/game.dart';
import '../../group/domain/group_repository.dart';
import '../domain/group_player.dart';
import '../domain/player_stats.dart';
import '../domain/players_repository.dart';
import '../domain/results_ratings.dart';

enum PlayersStatus { loading, ready, failed }

class PlayersState extends Equatable {
  const PlayersState({
    this.status = PlayersStatus.loading,
    this.group,
    this.players = const [],
    this.filter,
    this.failure,
    this.failureCount = 0,
    this.ratedGames = const [],
    this.elo = const {},
    this.pastGames = const [],
    this.stats = const {},
    this.removed = const [],
  });

  final PlayersStatus status;
  final CurrentGroup? group;

  /// Sorted: unrated first, then by rating (see [sortPlayers]).
  final List<GroupPlayer> players;

  /// Position filter; null = All.
  final Position? filter;

  /// Last failed save. [failureCount] changes every time, so the page can
  /// show the same message twice.
  final PlayersFailureKind? failure;
  final int failureCount;

  /// The group's games with teams and a score.
  final List<RatedGame> ratedGames;

  /// Results-based ratings by player id, replayed from [ratedGames] and
  /// the current manual ratings (so a rating change shows at once).
  final Map<String, EloRating> elo;

  /// The group's games whose kickoff has passed.
  final List<PastGame> pastGames;

  /// Record and streak by player id, from [ratedGames] and [pastGames].
  final Map<String, PlayerStats> stats;

  /// Players the organizer removed: not listed, but their manual ratings
  /// still seed [elo], as they do for team balancing.
  final List<GroupPlayer> removed;

  List<GroupPlayer> get visible => filter == null
      ? players
      : [
          for (final p in players)
            if (p.position == filter) p,
        ];

  GroupPlayer? player(String id) =>
      players.where((p) => p.id == id).firstOrNull;

  PlayersState copyWith({
    PlayersStatus? status,
    CurrentGroup? group,
    List<GroupPlayer>? players,
    Position? Function()? filter,
    PlayersFailureKind? failure,
    int? failureCount,
    List<RatedGame>? ratedGames,
    List<PastGame>? pastGames,
    List<GroupPlayer>? removed,
  }) {
    final nextPlayers = players ?? this.players;
    final nextRemoved = removed ?? this.removed;
    final nextGames = ratedGames ?? this.ratedGames;
    final nextPast = pastGames ?? this.pastGames;
    final recompute = players != null || ratedGames != null || removed != null;
    final recomputeStats = recompute || pastGames != null;
    return PlayersState(
      status: status ?? this.status,
      group: group ?? this.group,
      players: players ?? this.players,
      filter: filter != null ? filter() : this.filter,
      failure: failure ?? this.failure,
      failureCount: failureCount ?? this.failureCount,
      ratedGames: nextGames,
      elo: recompute ? _elo(nextGames, [...nextPlayers, ...nextRemoved]) : elo,
      pastGames: nextPast,
      stats: recomputeStats
          ? playerStats(
              players: nextPlayers,
              ratedGames: nextGames,
              pastGames: nextPast,
            )
          : stats,
      removed: nextRemoved,
    );
  }

  static Map<String, EloRating> _elo(
    List<RatedGame> games,
    List<GroupPlayer> players,
  ) => games.isEmpty
      ? const {}
      : resultsRatings(
          games,
          manual: {
            for (final p in players)
              if (p.rating != null) p.id: p.rating!.toDouble(),
          },
        );

  @override
  List<Object?> get props => [
    status,
    group,
    players,
    filter,
    failure,
    failureCount,
    ratedGames,
    elo,
    pastGames,
    stats,
    removed,
  ];
}

/// Players tab (Players.dc.html): private ratings, positions, adding
/// players. Changes save straight away and roll back if the save fails.
class PlayersCubit extends Cubit<PlayersState> {
  PlayersCubit({
    required GroupRepository groups,
    required PlayersRepository players,
    Stream<void> Function(String groupId)? changes,
    bool Function()? signedIn,
    Duration debounce = const Duration(milliseconds: 400),
  }) : _groups = groups,
       _repo = players,
       _changesFor = changes,
       _signedIn = signedIn ?? _always,
       _debounce = debounce,
       super(const PlayersState()) {
    // The header shows the group name; keep it current after a rename in
    // the Group tab.
    _renamed = groups.renamed.listen((r) {
      final g = state.group;
      if (g != null && g.id == r.groupId) {
        emit(state.copyWith(group: g.copyWith(name: r.name)));
      }
    });
    // Name/phone edits, including the organizer's own from the Group tab.
    _edited = players.edited.listen((e) {
      final p = state.player(e.id);
      if (p != null) _replace(p.copyWith(name: e.name, phone: () => e.phone));
    });
  }

  final GroupRepository _groups;
  final PlayersRepository _repo;
  late final StreamSubscription<void> _renamed;
  late final StreamSubscription<void> _edited;

  /// Live updates (players joining from the link), like the Games tab.
  final Stream<void> Function(String groupId)? _changesFor;
  final bool Function() _signedIn;
  final Duration _debounce;
  StreamSubscription<void>? _changes;
  Timer? _debounceTimer;
  static bool _always() => true;

  @override
  Future<void> close() {
    _renamed.cancel();
    _edited.cancel();
    _debounceTimer?.cancel();
    _changes?.cancel();
    return super.close();
  }

  Future<void> load() => _load();

  Future<void> _load({bool quiet = false}) async {
    if (state.group == null) {
      emit(state.copyWith(status: PlayersStatus.loading));
    }
    try {
      final group = state.group ?? await _groups.currentGroup();
      final (everyone, games, past) = await (
        _repo.fetchPlayers(group.id),
        _repo.fetchRatedGames(group.id),
        _repo.fetchPastGames(group.id),
      ).wait;
      if (isClosed) return;
      emit(
        state.copyWith(
          status: PlayersStatus.ready,
          group: group,
          players: sortPlayers(everyone.where((p) => !p.removed)),
          removed: [...everyone.where((p) => p.removed)],
          ratedGames: games,
          pastGames: past,
        ),
      );
      _changes ??= _changesFor?.call(group.id).listen((_) {
        _debounceTimer?.cancel();
        _debounceTimer = Timer(_debounce, _liveRefresh);
      });
    } catch (e) {
      debugPrint('Players load failed: $e');
      if (isClosed || quiet) return;
      // A failed pull-to-refresh keeps the list on screen.
      if (state.status == PlayersStatus.ready) {
        _fail(PlayersFailureKind.network);
      } else {
        emit(state.copyWith(status: PlayersStatus.failed));
      }
    }
  }

  Future<void> refresh() => load();

  /// After a live update: keeps the list on screen and stays quiet if it
  /// fails. Skipped once signed out (deleting the account fires updates).
  Future<void> _liveRefresh() async {
    if (isClosed || !_signedIn()) return;
    await _load(quiet: true);
  }

  void filterBy(Position? position) =>
      emit(state.copyWith(filter: () => position));

  /// Sets (or with null, clears) a rating. The list keeps its order while
  /// the sheet is open; it re-sorts on [resort].
  Future<void> rate(String playerId, int? rating) async {
    final before = state.player(playerId);
    if (before == null || before.rating == rating) return;
    _replace(before.copyWith(rating: () => rating));
    try {
      await _repo.setRating(playerId, rating);
    } on PlayersFailure catch (f) {
      if (isClosed) return;
      _replace(before);
      _fail(f.kind);
    }
  }

  Future<void> setPosition(String playerId, Position position) async {
    final before = state.player(playerId);
    if (before == null || before.position == position) return;
    _replace(before.copyWith(position: position));
    try {
      await _repo.setPosition(playerId, position);
    } on PlayersFailure catch (f) {
      if (isClosed) return;
      _replace(before);
      _fail(f.kind);
    }
  }

  /// Puts the list back in order (after the player sheet closes, so rows
  /// don't jump while the organizer is rating).
  void resort() => emit(state.copyWith(players: sortPlayers(state.players)));

  /// Adds a player, or brings back a removed one with the same phone
  /// (returned, so the sheet can say so). Throws [PlayersFailure] so the
  /// add sheet can show the error next to the form.
  Future<AddedPlayer?> add({
    required String name,
    String? phone,
    Position? position,
    int? rating,
  }) async {
    final group = state.group;
    if (group == null) {
      throw const PlayersFailure(PlayersFailureKind.unknown);
    }
    final added = await _repo.addPlayer(
      groupId: group.id,
      name: name,
      phone: phone,
      position: position,
      rating: rating,
    );
    if (isClosed) return added;
    final p = added.player.copyWith(removed: false);
    emit(
      state.copyWith(
        players: sortPlayers([...state.players.where((x) => x.id != p.id), p]),
        removed: [...state.removed.where((x) => x.id != p.id)],
      ),
    );
    return added;
  }

  /// Hides a player (they've been in games, so their history stays).
  /// Returns false if it didn't save; the page shows why.
  Future<bool> remove(String playerId) async {
    final p = state.player(playerId);
    if (p == null || p.isOrganizer) return false;
    _hide(p);
    try {
      await _repo.removePlayer(playerId);
      return true;
    } on PlayersFailure catch (f) {
      if (isClosed) return false;
      _show(p);
      _fail(f.kind);
      return false;
    }
  }

  /// Undo for [remove].
  Future<void> undoRemove(String playerId) async {
    final p = state.removed.where((x) => x.id == playerId).firstOrNull;
    if (p == null) return;
    _show(p);
    try {
      await _repo.restorePlayer(playerId);
    } on PlayersFailure catch (f) {
      if (isClosed) return;
      _hide(p);
      _fail(f.kind);
    }
  }

  /// Deletes a player who has never been in a game. Returns false if it
  /// didn't happen (offline, or they've joined a game since).
  Future<bool> delete(String playerId) async {
    final p = state.player(playerId);
    if (p == null || p.isOrganizer || p.hasHistory) return false;
    emit(state.copyWith(players: [...state.players.where((x) => x != p)]));
    try {
      await _repo.deletePlayer(playerId);
      return true;
    } on PlayersFailure catch (f) {
      if (isClosed) return false;
      emit(state.copyWith(players: sortPlayers([...state.players, p])));
      _fail(f.kind);
      return false;
    }
  }

  void _hide(GroupPlayer p) => emit(
    state.copyWith(
      players: [...state.players.where((x) => x.id != p.id)],
      removed: [...state.removed, p.copyWith(removed: true)],
    ),
  );

  void _show(GroupPlayer p) => emit(
    state.copyWith(
      players: sortPlayers([
        ...state.players.where((x) => x.id != p.id),
        p.copyWith(removed: false),
      ]),
      removed: [...state.removed.where((x) => x.id != p.id)],
    ),
  );

  /// Saves a new name and phone. Throws [PlayersFailure] so the edit sheet
  /// can show the error next to the form. The list updates from
  /// [PlayersRepository.edited].
  Future<void> edit(String playerId, {required String name, String? phone}) =>
      _repo.updatePlayer(playerId, name: name, phone: phone);

  void _replace(GroupPlayer p) => emit(
    state.copyWith(
      players: [for (final x in state.players) x.id == p.id ? p : x],
    ),
  );

  void _fail(PlayersFailureKind kind) =>
      emit(state.copyWith(failure: kind, failureCount: state.failureCount + 1));
}
