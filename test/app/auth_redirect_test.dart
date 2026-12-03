import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_in/app/router/auth_redirect.dart';
import 'package:pitch_in/app/router/routes.dart';
import 'package:pitch_in/features/auth/presentation/session/session_cubit.dart';

String? redirect(SessionStatus s, String location) =>
    authRedirect(s, Uri.parse(location));

void main() {
  group('authRedirect', () {
    test('join links are public in every state', () {
      for (final s in SessionStatus.values) {
        expect(redirect(s, Routes.join('abc')), isNull, reason: '$s');
      }
    });

    test('loading and failed wait on the splash, remembering the target', () {
      for (final s in [SessionStatus.loading, SessionStatus.failed]) {
        expect(redirect(s, Routes.splash), isNull);
        expect(redirect(s, Routes.signIn), Routes.splash);
        expect(
          redirect(s, Routes.game('g1')),
          '/?from=${Uri.encodeQueryComponent('/games/g1')}',
        );
      }
    });

    test('signed out always goes to sign-in', () {
      expect(redirect(SessionStatus.signedOut, Routes.games), Routes.signIn);
      expect(redirect(SessionStatus.signedOut, Routes.setup), Routes.signIn);
      expect(redirect(SessionStatus.signedOut, Routes.signIn), isNull);
    });

    test('no group yet goes to setup', () {
      expect(redirect(SessionStatus.needsSetup, Routes.signIn), Routes.setup);
      expect(redirect(SessionStatus.needsSetup, Routes.games), Routes.setup);
      expect(redirect(SessionStatus.needsSetup, Routes.setup), isNull);
    });

    test('ready leaves auth screens for Games and stays elsewhere', () {
      for (final from in [Routes.splash, Routes.signIn, Routes.setup]) {
        expect(redirect(SessionStatus.ready, from), Routes.games);
      }
      expect(redirect(SessionStatus.ready, Routes.players), isNull);
      expect(redirect(SessionStatus.ready, Routes.game('g1')), isNull);
    });

    test('ready resumes a remembered deep link', () {
      expect(
        redirect(SessionStatus.ready, '/?from=%2Fgames%2Fg1%2Fteams'),
        '/games/g1/teams',
      );
    });

    test('ready ignores unsafe or auth-screen targets', () {
      for (final bad in ['https://evil.example', '/sign-in', 'games']) {
        final loc = Uri(path: '/', queryParameters: {'from': bad}).toString();
        expect(redirect(SessionStatus.ready, loc), Routes.games, reason: bad);
      }
    });
  });
}
