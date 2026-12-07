import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_in/features/auth/domain/auth_failure.dart';
import 'package:pitch_in/features/auth/presentation/sign_in/sign_in_cubit.dart';

import '../../helpers/fakes.dart';

void main() {
  test('shows loading, then returns to idle on success', () async {
    final auth = FakeAuthRepository()..signInGate = Completer();
    final c = SignInCubit(auth);
    final done = c.signInWithGoogle();
    expect(c.state.loading, isTrue);
    auth.signInGate!.complete();
    await done;
    expect(c.state, const SignInState());
    await c.close();
  });

  test('ignores taps while already signing in', () async {
    final auth = FakeAuthRepository()..signInGate = Completer();
    final c = SignInCubit(auth);
    final first = c.signInWithGoogle();
    await c.signInWithGoogle();
    auth.signInGate!.complete();
    await first;
    expect(auth.signInCalls, 1);
    await c.close();
  });

  test('cancelling is not an error', () async {
    final auth = FakeAuthRepository()
      ..nextFailure = const AuthFailure(AuthFailureKind.cancelled);
    final c = SignInCubit(auth);
    await c.signInWithGoogle();
    expect(c.state, const SignInState());
    await c.close();
  });

  test('other failures are surfaced', () async {
    const failure = AuthFailure(AuthFailureKind.network);
    final auth = FakeAuthRepository()..nextFailure = failure;
    final c = SignInCubit(auth);
    await c.signInWithGoogle();
    expect(c.state.failure, failure);
    expect(c.state.loading, isFalse);
    await c.close();
  });
}
