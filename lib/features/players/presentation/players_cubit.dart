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
  }) {
    final nextPlayers = players ?? this.players;
    final nextGames = ratedGames ?? this.ratedGames;
    final nextPast = pastGames ?? this.pastGames;
    final recompute = players != null || ratedGames != null;
    final recomputeStats = recompute || pastGames != null;
    return PlayersState(
      status: status ?? this.status,
      group: group ?? this.group,
      players: players ?? this.players,
      filter: filter != null ? filter() : this.filter,
      failure: failure ?? this.failure,
      failureCount: failureCount ?? this.failureCount,
      ratedGames: nextGames,
      elo: recompute ? _elo(nextGames, nextPlayers) : elo,
      pastGames: nextPast,
      stats: recomputeStats
          ? playerStats(
              players: nextPlayers,
              ratedGames: nextGames,
              pastGames: nextPast,
            )
          : stats,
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
  ];
}

/// Players tab (Players.dc.html): private ratings, positions, adding
/// players. Changes save straight away and roll back if the save fails.
class PlayersCubit extends Cubit<PlayersState> {
  PlayersCubit({
    required GroupRepository groups,
    required PlayersRepository players,
  }) : _groups = groups,
       _repo = players,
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

  @override
  Future<void> close() {
    _renamed.cancel();
    _edited.cancel();
    return super.close();
  }

  Future<void> load() async {
    if (state.group == null) {
      emit(state.copyWith(status: PlayersStatus.loading));
    }
    try {
      final group = state.group ?? await _groups.currentGroup();
      final (players, games, past) = await (
        _repo.fetchPlayers(group.id),
        _repo.fetchRatedGames(group.id),
        _repo.fetchPastGames(group.id),
      ).wait;
      if (isClosed) return;
      emit(
        state.copyWith(
          status: PlayersStatus.ready,
          group: group,
          players: sortPlayers(players),
          ratedGames: games,
          pastGames: past,
        ),
      );
    } catch (e) {
      debugPrint('Players load failed: $e');
      if (isClosed) return;
      // A failed pull-to-refresh keeps the list on screen.
      if (state.status == PlayersStatus.ready) {
        _fail(PlayersFailureKind.network);
      } else {
        emit(state.copyWith(status: PlayersStatus.failed));
      }
    }
  }

  Future<void> refresh() => load();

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

  /// Adds a player. Throws [PlayersFailure] so the add sheet can show the
  /// error next to the form.
  Future<void> add({
    required String name,
    String? phone,
    Position? position,
    int? rating,
  }) async {
    final group = state.group;
    if (group == null) {
      throw const PlayersFailure(PlayersFailureKind.unknown);
    }
    final player = await _repo.addPlayer(
      groupId: group.id,
      name: name,
      phone: phone,
      position: position,
      rating: rating,
    );
    if (isClosed) return;
    emit(state.copyWith(players: sortPlayers([...state.players, player])));
  }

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
