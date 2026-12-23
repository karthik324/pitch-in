import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/env.dart';
import '../../../group/domain/group_repository.dart';
import '../../../players/domain/players_repository.dart';
import '../../domain/game.dart';
import '../../domain/game_messages.dart';
import '../../domain/game_summary.dart';
import '../../domain/games_repository.dart';

enum HomeStatus { loading, loaded, failed }

class HomeState extends Equatable {
  const HomeState({
    this.status = HomeStatus.loading,
    this.group,
    this.games = const [],
    this.now,
  });

  final HomeStatus status;
  final CurrentGroup? group;
  final List<Game> games;

  /// When [games] were loaded; "next" and "past" are relative to it.
  final DateTime? now;

  GamesOverview get overview =>
      GamesOverview(games, now: now ?? DateTime.now());

  HomeState copyWith({
    HomeStatus? status,
    CurrentGroup? group,
    List<Game>? games,
    DateTime? now,
  }) => HomeState(
    status: status ?? this.status,
    group: group ?? this.group,
    games: games ?? this.games,
    now: now ?? this.now,
  );

  @override
  List<Object?> get props => [status, group, games, now];
}

/// Games tab (Main.dc.html): next game, payments, past games. Stays live
/// while open, so the slot count moves as players join from the link.
class HomeCubit extends Cubit<HomeState> {
  HomeCubit({
    required GroupRepository groups,
    required GamesRepository games,
    DateTime Function()? clock,
    Uri? Function(String gameId)? joinLinkFor,
    bool Function()? signedIn,
    Stream<PlayerEdit>? playerEdits,
    Duration debounce = const Duration(milliseconds: 400),
  }) : _groups = groups,
       _games = games,
       _clock = clock ?? DateTime.now,
       _joinLinkFor = joinLinkFor ?? Env.joinLink,
       _signedIn = signedIn ?? _always,
       _debounce = debounce,
       super(const HomeState()) {
    // The greeting uses the organizer's own name; follow edits to it.
    _edits = playerEdits?.listen((e) {
      final g = state.group;
      if (e.isMe && g != null && !isClosed) {
        emit(state.copyWith(group: g.copyWith(organizerName: e.name)));
      }
    });
  }

  final GroupRepository _groups;
  final GamesRepository _games;
  final DateTime Function() _clock;
  final Uri? Function(String gameId) _joinLinkFor;
  final bool Function() _signedIn;
  static bool _always() => true;
  final Duration _debounce;

  StreamSubscription<void>? _changes;
  StreamSubscription<PlayerEdit>? _edits;
  Timer? _debounceTimer;

  Future<void> load() async {
    emit(state.copyWith(status: HomeStatus.loading));
    try {
      final group = state.group ?? await _groups.currentGroup();
      final games = await _games.fetchGames(group.id);
      if (isClosed) return;
      emit(
        HomeState(
          status: HomeStatus.loaded,
          group: group,
          games: games,
          now: _clock(),
        ),
      );
      _changes ??= _games.changes(group.id).listen((_) => _scheduleRefresh());
    } catch (e) {
      debugPrint('Home load failed: $e');
      if (!isClosed) emit(state.copyWith(status: HomeStatus.failed));
    }
  }

  /// Pull-to-refresh and live updates. Keeps current data on screen; a
  /// failed refresh leaves it as it was. Skipped once signed out: deleting
  /// the account fires live updates (its games go) just as the session ends,
  /// and the tab is about to close anyway.
  Future<void> refresh() async {
    if (isClosed || !_signedIn()) return;
    final group = state.group;
    if (group == null) return load();
    try {
      final games = await _games.fetchGames(group.id);
      if (isClosed) return;
      emit(
        state.copyWith(status: HomeStatus.loaded, games: games, now: _clock()),
      );
    } catch (e) {
      debugPrint('Home refresh failed: $e');
    }
  }

  // Several players joining at once → one refetch.
  void _scheduleRefresh() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(_debounce, refresh);
  }

  /// The announcement to post in WhatsApp (PLAN.md §4.6), or null when the
  /// join link isn't configured yet (JOIN_BASE_URL).
  String? announcementFor(Game game) {
    final link = _joinLinkFor(game.id);
    if (link == null) return null;
    return GameMessages.announcement(game, joinLink: link, now: _clock());
  }

  @override
  Future<void> close() async {
    _debounceTimer?.cancel();
    await _changes?.cancel();
    await _edits?.cancel();
    return super.close();
  }
}
