import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/env.dart';
import '../../../../core/sharing/clipboard_service.dart';
import '../../domain/game.dart';
import '../../domain/game_details.dart';
import '../../domain/game_details_repository.dart';
import '../../domain/game_messages.dart';

enum GameDetailsStatus { loading, loaded, notFound, failed }

enum GameDetailsTab { players, payments }

class GameDetailsState extends Equatable {
  const GameDetailsState({
    this.status = GameDetailsStatus.loading,
    this.game,
    this.tab = GameDetailsTab.players,
    this.busy = const {},
  });

  final GameDetailsStatus status;
  final Game? game;
  final GameDetailsTab tab;

  /// Participation ids with a write in flight (their buttons show progress).
  final Set<String> busy;

  GameDetails? get details => game == null ? null : GameDetails(game!);

  GameDetailsState copyWith({
    GameDetailsStatus? status,
    Game? game,
    GameDetailsTab? tab,
    Set<String>? busy,
  }) => GameDetailsState(
    status: status ?? this.status,
    game: game ?? this.game,
    tab: tab ?? this.tab,
    busy: busy ?? this.busy,
  );

  @override
  List<Object?> get props => [status, game, tab, busy];
}

/// Result of a swap (manual, or automatic after an organizer-side dropout),
/// for the "Notify / Copy for group" sheet.
class SwapOutcome extends Equatable {
  const SwapOutcome({required this.joined, required this.dropped});

  final Participation joined;
  final Participation dropped;

  @override
  List<Object?> get props => [joined, dropped];
}

/// Game details (Game.dc.html). Actions return a result for the page to
/// show (snackbar / sheet); they never throw.
class GameDetailsCubit extends Cubit<GameDetailsState> {
  GameDetailsCubit({
    required this.gameId,
    required GameDetailsRepository repository,
    required ClipboardService clipboard,
    DateTime Function()? clock,
    Uri? Function(String gameId)? joinLinkFor,
    Duration debounce = const Duration(milliseconds: 400),
  }) : _repo = repository,
       _clipboard = clipboard,
       _clock = clock ?? DateTime.now,
       _joinLinkFor = joinLinkFor ?? Env.joinLink,
       _debounce = debounce,
       super(const GameDetailsState());

  final String gameId;
  final GameDetailsRepository _repo;
  final ClipboardService _clipboard;
  final DateTime Function() _clock;
  final Uri? Function(String gameId) _joinLinkFor;
  final Duration _debounce;

  StreamSubscription<void>? _changes;
  Timer? _timer;

  DateTime get now => _clock();

  Future<void> load() async {
    emit(state.copyWith(status: GameDetailsStatus.loading));
    await _fetch(showFailure: true);
    _changes ??= _repo.changes(gameId).listen((_) {
      _timer?.cancel();
      _timer = Timer(_debounce, () => _fetch(showFailure: false));
    });
  }

  Future<void> refresh() => _fetch(showFailure: false);

  Future<void> _fetch({required bool showFailure}) async {
    try {
      final game = await _repo.fetchGame(gameId);
      if (isClosed) return;
      emit(
        game == null
            ? state.copyWith(status: GameDetailsStatus.notFound)
            : state.copyWith(status: GameDetailsStatus.loaded, game: game),
      );
    } catch (e) {
      debugPrint('Game details load failed: $e');
      if (!isClosed && showFailure) {
        emit(state.copyWith(status: GameDetailsStatus.failed));
      }
    }
  }

  void selectTab(GameDetailsTab tab) => emit(state.copyWith(tab: tab));

  Future<bool> _write(String id, Future<void> Function() action) async {
    if (state.busy.contains(id)) return false;
    emit(state.copyWith(busy: {...state.busy, id}));
    try {
      await action();
      await _fetch(showFailure: false);
      return true;
    } catch (e) {
      debugPrint('Game details write failed: $e');
      return false;
    } finally {
      if (!isClosed) {
        emit(state.copyWith(busy: {...state.busy}..remove(id)));
      }
    }
  }

  /// The score can be entered once the game has kicked off.
  bool get canEnterResult {
    final g = state.game;
    return g != null && !_clock().isBefore(g.dateTime);
  }

  Future<bool> saveResult({required int blue, required int white}) => _write(
    _resultKey,
    () => _repo.saveResult(gameId, blue: blue, white: white),
  );

  Future<bool> removeResult() =>
      _write(_resultKey, () => _repo.removeResult(gameId));

  static const _resultKey = 'result';

  /// Confirm an "I've paid" claim, or mark paid directly (cash).
  Future<bool> markPaid(Participation p) =>
      _write(p.id, () => _repo.setPaymentStatus(p.id, PaymentStatus.confirmed));

  Future<bool> markUnpaid(Participation p) =>
      _write(p.id, () => _repo.setPaymentStatus(p.id, PaymentStatus.unpaid));

  /// Swap [backup] into the oldest open slot. Null on failure.
  Future<SwapOutcome?> swapIn(Participation backup) async {
    final details = state.details;
    if (details == null || details.openDropouts.isEmpty) return null;
    final dropped = details.openDropouts.first;
    final ok = await _write(
      backup.id,
      () => _repo.swapIn(droppedId: dropped.id, backupId: backup.id),
    );
    return ok ? SwapOutcome(joined: backup, dropped: dropped) : null;
  }

  /// Drop [p] out on their behalf. Returns (ok, automatic swap if one
  /// happened, i.e. there was exactly one backup).
  Future<(bool, SwapOutcome?)> dropOut(Participation p) async {
    final phone = p.phone;
    if (phone == null) return (false, null);
    final ok = await _write(
      p.id,
      () => _repo.dropOut(gameId: gameId, phone: phone),
    );
    if (!ok) return (false, null);
    final after = state.game?.participations.where((x) => x.id == p.id);
    final updated = after == null || after.isEmpty ? null : after.first;
    if (updated?.state == ParticipationState.replaced) {
      final joined = state.game!.participations.where(
        (x) => x.playerId == updated!.replacedBy,
      );
      if (joined.isNotEmpty) {
        return (true, SwapOutcome(joined: joined.first, dropped: updated!));
      }
    }
    return (true, null);
  }

  /// Copies the payment reminder. False when nobody owes anything.
  Future<bool> copyReminder() async {
    final details = state.details;
    if (details == null) return false;
    final names = [for (final p in details.stillToPay) p.name ?? 'Player'];
    if (names.isEmpty) return false;
    await _clipboard.copyText(
      GameMessages.paymentReminder(
        details.game,
        names: names,
        joinLink: _joinLinkFor(gameId),
        now: _clock(),
      ),
    );
    return true;
  }

  String youreInMessage() => GameMessages.youreIn(state.game!, now: _clock());

  Future<void> copyBackupInMessage(SwapOutcome swap) => _clipboard.copyText(
    GameMessages.backupIn(
      dropped: swap.dropped.name ?? 'A player',
      joined: swap.joined.name ?? 'a backup',
    ),
  );

  @override
  Future<void> close() async {
    _timer?.cancel();
    await _changes?.cancel();
    return super.close();
  }
}
