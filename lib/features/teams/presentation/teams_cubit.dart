import 'dart:async';
import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:team_balancer/team_balancer.dart';

import '../domain/reconcile.dart';
import '../domain/teams_data.dart';
import '../domain/teams_repository.dart';

/// Teams need at least two a side.
const kMinPlayersForTeams = 4;

/// Unrated players count as average until the organizer rates them.
const kDefaultSkill = 5.0;

/// Runs the balancer. The default runs it off the UI thread; tests pass a
/// synchronous one.
typedef BalanceFn =
    Future<TeamSplit> Function(List<BalancePlayer> players, TeamSplit? avoid);

Future<TeamSplit> balanceInBackground(
  List<BalancePlayer> players,
  TeamSplit? avoid,
) => compute(_balance, (players, avoid, Random().nextInt(1 << 31)));

TeamSplit _balance((List<BalancePlayer>, TeamSplit?, int) args) =>
    balance(args.$1, avoid: args.$2, random: Random(args.$3));

enum TeamsStatus { loading, ready, tooFew, notFound, failed }

enum SaveStatus { saved, saving, failed }

class TeamsState extends Equatable {
  const TeamsState({
    this.status = TeamsStatus.loading,
    this.data,
    this.split,
    this.selected,
    this.changes = const [],
    this.save = SaveStatus.saved,
    this.balancing = false,
  });

  final TeamsStatus status;
  final TeamsData? data;

  /// Blue = `teamA`, White = `teamB`. Player ids are `players.id`.
  final TeamSplit? split;

  /// First player tapped for a manual swap.
  final String? selected;

  /// What changed since the teams were made (backup swapped in, etc.).
  final List<String> changes;
  final SaveStatus save;
  final bool balancing;

  int get unrated => data?.players.where((p) => p.skill == null).length ?? 0;

  RosterPlayer? player(String id) =>
      data?.players.where((p) => p.playerId == id).firstOrNull;

  TeamsState copyWith({
    TeamsStatus? status,
    TeamsData? data,
    TeamSplit? split,
    String? Function()? selected,
    List<String>? changes,
    SaveStatus? save,
    bool? balancing,
  }) {
    return TeamsState(
      status: status ?? this.status,
      data: data ?? this.data,
      split: split ?? this.split,
      selected: selected != null ? selected() : this.selected,
      changes: changes ?? this.changes,
      save: save ?? this.save,
      balancing: balancing ?? this.balancing,
    );
  }

  @override
  List<Object?> get props => [
    status,
    data,
    split,
    selected,
    changes,
    save,
    balancing,
  ];
}

/// Balanced teams (Teams.dc.html, PLAN.md §4.5). Every change is saved
/// straight away.
class TeamsCubit extends Cubit<TeamsState> {
  TeamsCubit({
    required this.gameId,
    required TeamsRepository repository,
    BalanceFn balancer = balanceInBackground,
  }) : _repo = repository,
       _balancer = balancer,
       super(const TeamsState());

  final String gameId;
  final TeamsRepository _repo;
  final BalanceFn _balancer;
  StreamSubscription<void>? _sub;
  Future<void> _saves = Future.value();

  Future<void> load() async {
    emit(state.copyWith(status: TeamsStatus.loading));
    final TeamsData? data;
    try {
      data = await _repo.fetch(gameId);
    } catch (e) {
      debugPrint('Teams load failed: $e');
      if (!isClosed) emit(state.copyWith(status: TeamsStatus.failed));
      return;
    }
    if (isClosed) return;
    if (data == null) {
      emit(state.copyWith(status: TeamsStatus.notFound));
      return;
    }
    await _apply(data, current: data.saved, initial: true);
    _sub ??= _repo.changes(gameId).listen((_) => _refresh());
  }

  Future<void> _refresh() async {
    try {
      final data = await _repo.fetch(gameId);
      if (isClosed || data == null) return;
      await _apply(data, current: _currentTeams() ?? data.saved);
    } catch (e) {
      // Keep showing what we have; the next change will try again.
      debugPrint('Teams refresh failed: $e');
    }
  }

  /// Shows [data], keeping [current] teams (updated for who's playing now)
  /// or making new ones.
  Future<void> _apply(
    TeamsData data, {
    SavedTeams? current,
    bool initial = false,
  }) async {
    if (data.players.length < kMinPlayersForTeams) {
      emit(state.copyWith(status: TeamsStatus.tooFew, data: data));
      return;
    }
    if (current == null) {
      emit(state.copyWith(data: data));
      await _generate(clearChanges: true);
      return;
    }
    final r = reconcileTeams(current, data);
    emit(
      state.copyWith(
        status: TeamsStatus.ready,
        data: data,
        split: _toSplit(r.teams, data),
        selected: () => null,
        changes: initial ? r.changes : [...state.changes, ...r.changes],
      ),
    );
    if (r.changes.isNotEmpty) _save();
  }

  /// "Reshuffle": another of the best splits, different from now.
  Future<void> reshuffle() => _generate(avoid: state.split);

  /// "Rebalance" after players changed: fresh teams, notice cleared.
  Future<void> rebalance() => _generate(clearChanges: true);

  Future<void> _generate({TeamSplit? avoid, bool clearChanges = false}) async {
    final data = state.data;
    if (data == null || state.balancing) return;
    emit(state.copyWith(balancing: true, selected: () => null));
    final split = await _balancer(_players(data), avoid);
    if (isClosed) return;
    emit(
      state.copyWith(
        status: TeamsStatus.ready,
        split: split,
        balancing: false,
        changes: clearChanges ? const [] : null,
      ),
    );
    _save();
  }

  /// Tap-to-swap: first tap selects, a tap on the other team swaps, a tap on
  /// the same team moves the selection, tapping again deselects.
  void tap(String playerId) {
    final split = state.split;
    final sel = state.selected;
    if (split == null || state.balancing) return;
    if (sel == null || sel == playerId) {
      emit(state.copyWith(selected: () => sel == null ? playerId : null));
      return;
    }
    bool inBlue(String id) => split.teamA.any((p) => p.id == id);
    if (inBlue(sel) == inBlue(playerId)) {
      emit(state.copyWith(selected: () => playerId));
      return;
    }
    emit(
      state.copyWith(split: split.swap(sel, playerId), selected: () => null),
    );
    _save();
  }

  void dismissChanges() => emit(state.copyWith(changes: const []));

  void retrySave() => _save();

  SavedTeams? _currentTeams() {
    final s = state.split;
    if (s == null) return null;
    return SavedTeams(
      blue: [for (final p in s.teamA) p.id],
      white: [for (final p in s.teamB) p.id],
    );
  }

  /// Saves in order, so a quick swap after a reshuffle can't be overwritten
  /// by the older save finishing last.
  void _save() {
    final teams = _currentTeams();
    if (teams == null) return;
    emit(state.copyWith(save: SaveStatus.saving));
    _saves = _saves.then((_) async {
      try {
        await _repo.save(gameId, teams);
        if (!isClosed && _currentTeams() == teams) {
          emit(state.copyWith(save: SaveStatus.saved));
        }
      } catch (e) {
        debugPrint('Teams save failed: $e');
        if (!isClosed) emit(state.copyWith(save: SaveStatus.failed));
      }
    });
  }

  static List<BalancePlayer> _players(TeamsData data) => [
    for (final p in data.players)
      BalancePlayer(
        id: p.playerId,
        skill: p.skill ?? kDefaultSkill,
        position: p.position,
      ),
  ];

  static TeamSplit _toSplit(SavedTeams t, TeamsData data) {
    final byId = {for (final p in _players(data)) p.id: p};
    return TeamSplit(
      [for (final id in t.blue) ?byId[id]],
      [for (final id in t.white) ?byId[id]],
    );
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    await _saves;
    return super.close();
  }
}
