import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/auth_failure.dart';
import '../../domain/auth_repository.dart';

class SignInState extends Equatable {
  const SignInState({this.loading = false, this.failure});

  final bool loading;

  /// Last error to show. Never `cancelled`: backing out isn't an error.
  final AuthFailure? failure;

  @override
  List<Object?> get props => [loading, failure];
}

class SignInCubit extends Cubit<SignInState> {
  SignInCubit(this._auth) : super(const SignInState());

  final AuthRepository _auth;

  /// On success the session cubit sees the new user and the router moves on,
  /// so there's no "success" state here.
  Future<void> signInWithGoogle() async {
    if (state.loading) return;
    emit(const SignInState(loading: true));
    try {
      await _auth.signInWithGoogle();
      if (!isClosed) emit(const SignInState());
    } on AuthFailure catch (f) {
      if (isClosed) return;
      if (f.kind == AuthFailureKind.cancelled) {
        emit(const SignInState());
      } else {
        debugPrint('Sign-in failed: $f');
        emit(SignInState(failure: f));
      }
    }
  }
}
