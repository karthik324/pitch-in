import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../games/domain/new_game.dart';
import '../../players/domain/players_repository.dart';
import '../domain/group_repository.dart';
import '../domain/group_settings.dart';

enum GroupStatus { loading, ready, failed }

class GroupState extends Equatable {
  const GroupState({
    this.status = GroupStatus.loading,
    this.settings,
    this.failure,
    this.failureCount = 0,
  });

  final GroupStatus status;
  final GroupSettings? settings;

  /// Last failed save. [failureCount] changes every time, so the page can
  /// show the same message twice.
  final GroupFailure? failure;
  final int failureCount;

  GroupState copyWith({
    GroupStatus? status,
    GroupSettings? settings,
    GroupFailure? failure,
    int? failureCount,
  }) => GroupState(
    status: status ?? this.status,
    settings: settings ?? this.settings,
    failure: failure ?? this.failure,
    failureCount: failureCount ?? this.failureCount,
  );

  @override
  List<Object?> get props => [status, settings, failure, failureCount];
}

/// Group tab (Group.dc.html): name, game defaults, rules, profile.
/// Changes show at once and roll back if the save fails.
class GroupCubit extends Cubit<GroupState> {
  GroupCubit(this._repo, {required PlayersRepository players})
    : _players = players,
      super(const GroupState()) {
    // The organizer's own profile, edited here or from the Players tab.
    _edited = players.edited.listen((e) {
      final s = state.settings;
      if (!e.isMe || s == null || isClosed) return;
      emit(
        state.copyWith(
          settings: s.copyWith(myName: e.name, myPhone: () => e.phone),
        ),
      );
    });
  }

  final GroupRepository _repo;
  final PlayersRepository _players;
  late final StreamSubscription<PlayerEdit> _edited;

  @override
  Future<void> close() {
    _edited.cancel();
    return super.close();
  }

  String? _groupId;

  Future<void> load() async {
    if (state.settings == null) {
      emit(state.copyWith(status: GroupStatus.loading));
    }
    try {
      final id = _groupId ??= (await _repo.currentGroup()).id;
      final settings = await _repo.fetchSettings(id);
      if (isClosed) return;
      emit(state.copyWith(status: GroupStatus.ready, settings: settings));
    } catch (e) {
      debugPrint('Group load failed: $e');
      if (isClosed) return;
      // A failed pull-to-refresh keeps what's on screen.
      if (state.status == GroupStatus.ready) {
        _fail(const GroupFailure(network: true));
      } else {
        emit(state.copyWith(status: GroupStatus.failed));
      }
    }
  }

  Future<void> refresh() => load();

  Future<void> rename(String name) async {
    final before = state.settings;
    final trimmed = name.trim();
    if (before == null || trimmed == before.name) return;
    if (groupNameError(trimmed) != null) return;
    emit(state.copyWith(settings: before.copyWith(name: trimmed)));
    try {
      await _repo.rename(before.id, trimmed);
    } on GroupFailure catch (f) {
      _rollback(before, f, (s) => s.copyWith(name: before.name));
    }
  }

  /// Saves the organizer's own name and phone. Throws [PlayersFailure] so
  /// the edit sheet can show it; the card updates from
  /// [PlayersRepository.edited].
  Future<void> editMe({required String name, required String phone}) async {
    final id = state.settings?.myPlayerId;
    if (id == null) {
      throw const PlayersFailure(PlayersFailureKind.unknown);
    }
    await _players.updatePlayer(id, name: name, phone: phone);
  }

  Future<void> saveDefaults(GroupDefaults defaults) async {
    final before = state.settings;
    if (before == null || defaults == before.defaults) return;
    emit(state.copyWith(settings: before.copyWith(defaults: defaults)));
    try {
      await _repo.saveDefaults(before.id, defaults);
    } on GroupFailure catch (f) {
      _rollback(before, f, (s) => s.copyWith(defaults: before.defaults));
    }
  }

  Future<void> setLateDropout(int hours) async {
    final before = state.settings;
    if (before == null || hours == before.lateDropoutHours) return;
    emit(state.copyWith(settings: before.copyWith(lateDropoutHours: hours)));
    try {
      await _repo.saveLateDropout(before.id, hours);
    } on GroupFailure catch (f) {
      _rollback(
        before,
        f,
        (s) => s.copyWith(lateDropoutHours: before.lateDropoutHours),
      );
    }
  }

  /// Undoes only the field that failed, so another change made meanwhile
  /// (e.g. a rename while a default was saving) isn't lost.
  void _rollback(
    GroupSettings before,
    GroupFailure f,
    GroupSettings Function(GroupSettings now) undo,
  ) {
    if (isClosed) return;
    final now = state.settings ?? before;
    emit(state.copyWith(settings: undo(now)));
    _fail(f);
  }

  void _fail(GroupFailure f) =>
      emit(state.copyWith(failure: f, failureCount: state.failureCount + 1));
}
