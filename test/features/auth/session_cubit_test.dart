import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_in/features/auth/presentation/session/session_cubit.dart';

import '../../helpers/fakes.dart';

Future<SessionStatus> _settled(SessionCubit c) =>
    c.stream.map((s) => s.status).firstWhere((s) => s != SessionStatus.loading);

void main() {
  test('signed out when there is no session', () async {
    final c = SessionCubit(
      auth: FakeAuthRepository(),
      organizer: FakeOrganizerRepository(),
    );
    expect(await _settled(c), SessionStatus.signedOut);
    await c.close();
  });

  test('ready when the organizer already has a group', () async {
    final c = SessionCubit(
      auth: FakeAuthRepository(initialUserId: 'u1'),
      organizer: FakeOrganizerRepository(hasGroupResult: true),
    );
    expect(await _settled(c), SessionStatus.ready);
    expect(c.state.userId, 'u1');
    await c.close();
  });

  test('needs setup on first sign-in, ready after setupCompleted', () async {
    final c = SessionCubit(
      auth: FakeAuthRepository(initialUserId: 'u1'),
      organizer: FakeOrganizerRepository(hasGroupResult: false),
    );
    expect(await _settled(c), SessionStatus.needsSetup);
    c.setupCompleted();
    expect(c.state.status, SessionStatus.ready);
    await c.close();
  });

  test('failed group check can be retried', () async {
    final org = FakeOrganizerRepository()..error = Exception('offline');
    final c = SessionCubit(
      auth: FakeAuthRepository(initialUserId: 'u1'),
      organizer: org,
    );
    expect(await _settled(c), SessionStatus.failed);
    org.error = null;
    await c.retry();
    expect(c.state.status, SessionStatus.ready);
    await c.close();
  });

  test('follows sign-in and sign-out', () async {
    final auth = FakeAuthRepository();
    final c = SessionCubit(auth: auth, organizer: FakeOrganizerRepository());
    expect(await _settled(c), SessionStatus.signedOut);

    // Subscribe before acting so the event can't slip past.
    var next = _settled(c);
    auth.emitUser('u2');
    expect(await next, SessionStatus.ready);

    next = _settled(c);
    await c.signOut();
    expect(await next, SessionStatus.signedOut);
    expect(c.state.userId, isNull);
    await c.close();
  });
}
