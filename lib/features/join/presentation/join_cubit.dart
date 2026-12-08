import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:team_balancer/team_balancer.dart';

import '../../../core/phone/phone_number.dart';
import '../domain/device_identity.dart';
import '../domain/join_page_data.dart';
import '../domain/join_repository.dart';

/// Same limit as the database (players.name).
const kMaxPlayerNameLength = 40;

enum JoinStatus { loading, ready, notFound, loadFailed }

/// The action in flight, so only its button shows a spinner.
enum JoinAction { join, dropOut, claim }

class JoinState extends Equatable {
  const JoinState({
    this.status = JoinStatus.loading,
    this.data,
    this.saved,
    this.name = '',
    this.phone = '',
    this.position,
    this.showErrors = false,
    this.busy,
    this.failure,
    this.failureCount = 0,
  });

  final JoinStatus status;
  final JoinPageData? data;

  /// Remembered on this device after the first join.
  final SavedPlayer? saved;

  // The form (first visit, or a known visitor joining a new game).
  final String name;
  final String phone;
  final Position? position;

  /// Field errors only appear after the first "I'm in" tap.
  final bool showErrors;
  final JoinAction? busy;

  /// The last failed action. [failureCount] changes on every failure, so
  /// the page shows a message even when the same one repeats.
  final JoinFailureKind? failure;
  final int failureCount;

  MyEntry? get me => data?.me;

  String? get nameError {
    final n = name.trim();
    if (n.isEmpty) return 'Enter your name';
    if (n.length > kMaxPlayerNameLength) {
      return 'Keep it under $kMaxPlayerNameLength characters';
    }
    return null;
  }

  String? get phoneError {
    if (phone.trim().isEmpty) return 'Enter your phone number';
    if (PhoneNumber.parse(phone) == null) return 'Enter a valid phone number';
    return null;
  }

  String? get positionError => position == null ? 'Pick a position' : null;

  bool get isValid =>
      nameError == null && phoneError == null && positionError == null;

  JoinState copyWith({
    JoinStatus? status,
    JoinPageData? data,
    SavedPlayer? Function()? saved,
    String? name,
    String? phone,
    Position? Function()? position,
    bool? showErrors,
    JoinAction? Function()? busy,
    JoinFailureKind? Function()? failure,
    int? failureCount,
  }) {
    return JoinState(
      status: status ?? this.status,
      data: data ?? this.data,
      saved: saved != null ? saved() : this.saved,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      position: position != null ? position() : this.position,
      showErrors: showErrors ?? this.showErrors,
      busy: busy != null ? busy() : this.busy,
      failure: failure != null ? failure() : this.failure,
      failureCount: failureCount ?? this.failureCount,
    );
  }

  @override
  List<Object?> get props => [
    status,
    data,
    saved,
    name,
    phone,
    position,
    showErrors,
    busy,
    failure,
    failureCount,
  ];
}

/// The player join page (Join.dc.html, PLAN.md §4.2–4.4).
class JoinCubit extends Cubit<JoinState> {
  JoinCubit({
    required this.gameId,
    required JoinRepository repository,
    required DeviceIdentity identity,
    DateTime Function()? clock,
  }) : _repo = repository,
       now = clock ?? DateTime.now,
       _identity = identity,
       super(const JoinState());

  final String gameId;

  /// Injectable for tests (closed games, late dropouts).
  final DateTime Function() now;
  final JoinRepository _repo;
  final DeviceIdentity _identity;
  StreamSubscription<void>? _changes;

  static final _uuid = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
    caseSensitive: false,
  );

  Future<void> load() async {
    if (!_uuid.hasMatch(gameId)) {
      emit(state.copyWith(status: JoinStatus.notFound));
      return;
    }
    emit(state.copyWith(status: JoinStatus.loading));
    final saved = await _identity.load();
    if (isClosed) return;
    emit(
      state.copyWith(
        saved: () => saved,
        name: saved?.name ?? '',
        phone: saved?.phone ?? '',
        position: () => saved?.position,
      ),
    );
    await _fetch(initial: true);
    _changes ??= _repo.changes(gameId).listen((_) => _fetch());
  }

  /// Re-fetches without a spinner. On the first load, failures show the
  /// retry screen; later (live updates) they're ignored and the page keeps
  /// what it has.
  Future<void> _fetch({bool initial = false}) async {
    try {
      final data = await _repo.fetch(gameId, phone: state.saved?.phone);
      if (isClosed) return;
      if (data == null) {
        emit(state.copyWith(status: JoinStatus.notFound));
        return;
      }
      emit(state.copyWith(status: JoinStatus.ready, data: data));
    } on JoinFailure catch (f) {
      debugPrint('Join page load failed: $f');
      if (isClosed || !initial) return;
      emit(
        state.copyWith(
          status: f.kind == JoinFailureKind.notFound
              ? JoinStatus.notFound
              : JoinStatus.loadFailed,
        ),
      );
    }
  }

  void nameChanged(String v) => emit(state.copyWith(name: v));
  void phoneChanged(String v) => emit(state.copyWith(phone: v));
  void positionPicked(Position p) => emit(state.copyWith(position: () => p));

  /// "I'm in" from the form.
  Future<void> join() async {
    if (state.busy != null) return;
    if (!state.isValid) {
      emit(state.copyWith(showErrors: true));
      return;
    }
    final player = SavedPlayer(
      name: state.name.trim(),
      phone: PhoneNumber.parse(state.phone)!,
      position: state.position,
    );
    await _join(player);
  }

  /// "Join again" after dropping out, with the details already known.
  Future<void> rejoin() async {
    final saved = state.saved;
    final position = state.me?.position ?? saved?.position;
    if (state.busy != null || saved == null || position == null) return;
    await _join(
      SavedPlayer(name: saved.name, phone: saved.phone, position: position),
    );
  }

  Future<void> _join(SavedPlayer player) async {
    emit(state.copyWith(showErrors: true, busy: () => JoinAction.join));
    final ok = await _run(
      () => _repo.join(
        gameId: gameId,
        name: player.name,
        phone: player.phone,
        position: player.position!,
      ),
    );
    if (ok) {
      await _identity.save(player);
      if (isClosed) return;
      emit(state.copyWith(saved: () => player));
    }
    await _settle();
  }

  Future<void> dropOut() async {
    final phone = state.saved?.phone;
    if (state.busy != null || phone == null) return;
    emit(state.copyWith(busy: () => JoinAction.dropOut));
    await _run(() => _repo.dropOut(gameId: gameId, phone: phone));
    await _settle();
  }

  /// "I've paid".
  Future<void> claimPayment() async {
    final phone = state.saved?.phone;
    if (state.busy != null || phone == null) return;
    emit(state.copyWith(busy: () => JoinAction.claim));
    await _run(() => _repo.claimPayment(gameId: gameId, phone: phone));
    await _settle();
  }

  /// "Not you?": forget this device's player and show an empty form.
  Future<void> forgetMe() async {
    if (state.busy != null) return;
    await _identity.clear();
    if (isClosed) return;
    emit(
      state.copyWith(
        saved: () => null,
        name: '',
        phone: '',
        position: () => null,
        showErrors: false,
      ),
    );
    await _fetch();
  }

  Future<bool> _run(Future<void> Function() action) async {
    try {
      await action();
      return true;
    } on JoinFailure catch (f) {
      if (!isClosed) {
        emit(
          state.copyWith(
            failure: () => f.kind,
            failureCount: state.failureCount + 1,
          ),
        );
      }
      return false;
    }
  }

  /// After any action (success or not), show the server's current state.
  Future<void> _settle() async {
    await _fetch();
    if (!isClosed) emit(state.copyWith(busy: () => null));
  }

  @override
  Future<void> close() async {
    await _changes?.cancel();
    return super.close();
  }
}
