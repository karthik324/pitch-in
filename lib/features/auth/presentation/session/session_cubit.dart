import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/auth_repository.dart';
import '../../domain/organizer_repository.dart';

enum SessionStatus {
  /// Restoring the session or checking whether the organizer has a group.
  loading,
  signedOut,

  /// Signed in, but first-time setup (group + player profile) isn't done.
  needsSetup,
  ready,

  /// Signed in, but the group check failed (usually offline). Retryable.
  failed,
}

class SessionState extends Equatable {
  const SessionState(this.status, {this.userId});

  final SessionStatus status;
  final String? userId;

  @override
  List<Object?> get props => [status, userId];
}

/// App-wide organizer session. Drives the router's auth redirect.
class SessionCubit extends Cubit<SessionState> {
  SessionCubit({
    required AuthRepository auth,
    required OrganizerRepository organizer,
  }) : _auth = auth,
       _organizer = organizer,
       super(const SessionState(SessionStatus.loading)) {
    _sub = _auth.userIdChanges.distinct().listen(_onUserId);
  }

  final AuthRepository _auth;
  final OrganizerRepository _organizer;
  late final StreamSubscription<String?> _sub;

  Future<void> _onUserId(String? userId) async {
    if (userId == null) {
      emit(const SessionState(SessionStatus.signedOut));
      return;
    }
    emit(SessionState(SessionStatus.loading, userId: userId));
    await _checkGroup(userId);
  }

  Future<void> _checkGroup(String userId) async {
    try {
      final hasGroup = await _organizer.hasGroup();
      if (isClosed || state.userId != userId) return; // signed out meanwhile
      emit(
        SessionState(
          hasGroup ? SessionStatus.ready : SessionStatus.needsSetup,
          userId: userId,
        ),
      );
    } catch (e) {
      debugPrint('Group check failed: $e');
      if (isClosed || state.userId != userId) return;
      emit(SessionState(SessionStatus.failed, userId: userId));
    }
  }

  Future<void> retry() async {
    final userId = state.userId;
    if (userId == null) return;
    emit(SessionState(SessionStatus.loading, userId: userId));
    await _checkGroup(userId);
  }

  /// Called by first-time setup once the group exists.
  void setupCompleted() {
    if (state.userId == null) return;
    emit(SessionState(SessionStatus.ready, userId: state.userId));
  }

  Future<void> signOut() => _auth.signOut();

  /// Throws [AuthFailure] if nothing was deleted. On success the session
  /// goes to signed out (the router shows sign-in).
  Future<void> deleteAccount() => _auth.deleteAccount();

  @override
  Future<void> close() async {
    await _sub.cancel();
    return super.close();
  }
}
