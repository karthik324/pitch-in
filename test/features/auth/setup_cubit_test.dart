import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_in/features/auth/domain/organizer_repository.dart';
import 'package:pitch_in/features/auth/presentation/session/session_cubit.dart';
import 'package:pitch_in/features/auth/presentation/setup/setup_cubit.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakeOrganizerRepository org;
  late SessionCubit session;

  setUp(() async {
    org = FakeOrganizerRepository(hasGroupResult: false);
    session = SessionCubit(
      auth: FakeAuthRepository(initialUserId: 'u1'),
      organizer: org,
    );
    await session.stream.firstWhere(
      (s) => s.status == SessionStatus.needsSetup,
    );
  });
  tearDown(() => session.close());

  SetupCubit build({String? name = 'Karthik'}) =>
      SetupCubit(organizer: org, session: session, initialName: name);

  SetupCubit filled() => build()
    ..phoneChanged('98765 43210')
    ..groupNameChanged('  Sunday Ballers ');

  test('pre-fills the name from Google', () {
    expect(build(name: '  Karthik D ').state.name, 'Karthik D');
    expect(build(name: null).state.name, '');
  });

  test('errors stay hidden until the first submit', () async {
    final c = build(name: null);
    expect(c.state.showErrors, isFalse);
    await c.submit();
    expect(c.state.showErrors, isTrue);
    expect(c.state.nameError, isNotNull);
    expect(c.state.phoneError, 'Enter your phone number');
    expect(c.state.groupNameError, isNotNull);
    expect(org.createCalls, isEmpty);
  });

  test('rejects an invalid phone and over-long names', () async {
    final c = build()
      ..phoneChanged('12345')
      ..groupNameChanged('x' * 61)
      ..nameChanged('y' * 41);
    await c.submit();
    expect(c.state.phoneError, 'Enter a valid phone number');
    expect(c.state.groupNameError, contains('60'));
    expect(c.state.nameError, contains('40'));
    expect(org.createCalls, isEmpty);
  });

  test(
    'creates the group with trimmed values and a normalized phone',
    () async {
      final c = filled();
      await c.submit();
      expect(org.createCalls.single, (
        groupName: 'Sunday Ballers',
        name: 'Karthik',
        phone: '+919876543210',
      ));
      expect(session.state.status, SessionStatus.ready);
    },
  );

  test('ignores a second tap while submitting', () async {
    org.createGate = Completer();
    final c = filled();
    final first = c.submit();
    expect(c.state.submitting, isTrue);
    await c.submit();
    org.createGate!.complete();
    await first;
    expect(org.createCalls, hasLength(1));
  });

  test('a dropped connection after the server created the group still '
      'finishes, so a retry cannot create a second group', () async {
    org
      ..createFailure = const SetupFailure(SetupFailureKind.network)
      ..createsDespiteFailure = true;
    final c = filled();
    await c.submit();
    expect(c.state.failure, isNull);
    expect(session.state.status, SessionStatus.ready);
  });

  test('a real failure is shown and can be retried', () async {
    org.createFailure = const SetupFailure(SetupFailureKind.network);
    final c = filled();
    await c.submit();
    expect(c.state.failure?.kind, SetupFailureKind.network);
    expect(c.state.submitting, isFalse);
    expect(session.state.status, SessionStatus.needsSetup);

    org.createFailure = null;
    await c.submit();
    expect(c.state.failure, isNull);
    expect(session.state.status, SessionStatus.ready);
  });
}
