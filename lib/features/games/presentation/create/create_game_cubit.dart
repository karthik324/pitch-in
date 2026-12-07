import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/config/env.dart';
import '../../../../core/sharing/clipboard_service.dart';
import '../../../group/domain/group_repository.dart';
import '../../domain/game_messages.dart';
import '../../domain/games_repository.dart';
import '../../domain/new_game.dart';

enum CreateGameStatus { loading, ready, loadFailed, created }

class CreateGameState extends Equatable {
  const CreateGameState({
    this.status = CreateGameStatus.loading,
    this.form = const NewGameForm(),
    this.initial = const NewGameForm(),
    this.showErrors = false,
    this.submitting = false,
    this.failure,
    this.announcementCopied = false,
  });

  final CreateGameStatus status;
  final NewGameForm form;

  /// The pre-filled form, to tell whether anything was changed.
  final NewGameForm initial;
  final bool showErrors;
  final bool submitting;
  final CreateGameFailure? failure;

  /// After creating: whether the announcement went to the clipboard (false
  /// when JOIN_BASE_URL isn't set).
  final bool announcementCopied;

  bool get isDirty => form != initial;

  CreateGameState copyWith({
    CreateGameStatus? status,
    NewGameForm? form,
    NewGameForm? initial,
    bool? showErrors,
    bool? submitting,
    CreateGameFailure? Function()? failure,
    bool? announcementCopied,
  }) => CreateGameState(
    status: status ?? this.status,
    form: form ?? this.form,
    initial: initial ?? this.initial,
    showErrors: showErrors ?? this.showErrors,
    submitting: submitting ?? this.submitting,
    failure: failure != null ? failure() : this.failure,
    announcementCopied: announcementCopied ?? this.announcementCopied,
  );

  @override
  List<Object?> get props => [
    status,
    form,
    initial,
    showErrors,
    submitting,
    failure?.kind,
    announcementCopied,
  ];
}

/// New game (Create.dc.html).
class CreateGameCubit extends Cubit<CreateGameState> {
  CreateGameCubit({
    required GroupRepository groups,
    required GamesRepository games,
    required ClipboardService clipboard,
    DateTime Function()? clock,
    Uri? Function(String gameId)? joinLinkFor,
    String Function()? newId,
  }) : _groups = groups,
       _games = games,
       _clipboard = clipboard,
       _clock = clock ?? DateTime.now,
       _joinLinkFor = joinLinkFor ?? Env.joinLink,
       _newId = newId ?? const Uuid().v4,
       super(const CreateGameState());

  final GroupRepository _groups;
  final GamesRepository _games;
  final ClipboardService _clipboard;
  final DateTime Function() _clock;
  final Uri? Function(String gameId) _joinLinkFor;
  final String Function() _newId;

  String? _groupId;

  /// One id per form, reused on retry, so a retry after a dropped
  /// connection finds the game instead of creating a second one.
  String? _gameId;

  Future<void> load() async {
    emit(state.copyWith(status: CreateGameStatus.loading));
    try {
      _groupId ??= (await _groups.currentGroup()).id;
    } catch (e) {
      debugPrint('New game: group load failed: $e');
      if (!isClosed) emit(state.copyWith(status: CreateGameStatus.loadFailed));
      return;
    }

    var form = const NewGameForm();
    try {
      final (defaults, last) = await _games.prefillData(_groupId!);
      form = prefillNewGame(defaults: defaults, lastGame: last, now: _clock());
    } catch (e) {
      // Pre-fill is a convenience; a blank form still works.
      debugPrint('New game: pre-fill failed: $e');
    }
    if (!isClosed) {
      emit(
        state.copyWith(
          status: CreateGameStatus.ready,
          form: form,
          initial: form,
        ),
      );
    }
  }

  void _update(NewGameForm form) => emit(state.copyWith(form: form));

  void turfChanged(String v) => _update(state.form.copyWith(turf: v));
  void dateChanged(DateTime d) => _update(state.form.copyWith(date: d));
  void timeChanged(Kickoff t) => _update(state.form.copyWith(time: t));
  void formatChanged(int perSide) =>
      _update(state.form.copyWith(playersPerSide: perSide));

  /// [text] as typed, e.g. "2,800".
  void costChanged(String text) {
    final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
    _update(
      state.form.copyWith(
        costRupees: () => digits.isEmpty ? null : int.parse(digits),
      ),
    );
  }

  Future<void> submit() async {
    if (state.submitting || state.status != CreateGameStatus.ready) return;
    final now = _clock();
    final form = state.form;
    if (!form.isValid(now)) {
      emit(state.copyWith(showErrors: true));
      return;
    }

    emit(
      state.copyWith(showErrors: true, submitting: true, failure: () => null),
    );
    try {
      final game = await _games.createGame(
        id: _gameId ??= _newId(),
        groupId: _groupId!,
        turf: form.turf.trim(),
        kickoff: form.kickoff!,
        totalCostRupees: form.costRupees!,
        slots: form.slots,
      );

      var copied = false;
      final link = _joinLinkFor(game.id);
      if (link != null) {
        try {
          await _clipboard.copyText(
            GameMessages.announcement(game, joinLink: link, now: _clock()),
          );
          copied = true;
        } catch (e) {
          debugPrint('Copy failed: $e');
        }
      }
      if (!isClosed) {
        emit(
          state.copyWith(
            status: CreateGameStatus.created,
            submitting: false,
            announcementCopied: copied,
          ),
        );
      }
    } on CreateGameFailure catch (f) {
      debugPrint('Create game failed: $f');
      if (!isClosed) {
        emit(state.copyWith(submitting: false, failure: () => f));
      }
    }
  }
}
