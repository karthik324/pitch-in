import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pitch_in/app/app.dart';
import 'package:pitch_in/app/router/routes.dart';
import 'package:pitch_in/features/auth/domain/auth_failure.dart';
import 'package:pitch_in/features/auth/presentation/sign_in_page.dart';

import '../helpers/fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<FakeAuthRepository> pumpApp(
    WidgetTester tester, {
    String? userId,
    bool hasGroup = true,
    String initialLocation = Routes.splash,
  }) async {
    final auth = FakeAuthRepository(initialUserId: userId);
    await tester.pumpWidget(
      PitchInApp(
        authRepository: auth,
        organizerRepository: FakeOrganizerRepository(hasGroupResult: hasGroup),
        initialLocation: initialLocation,
      ),
    );
    await tester.pumpAndSettle();
    return auth;
  }

  group('Sign in', () {
    testWidgets('signed-out organizer lands on the sign-in screen', (
      tester,
    ) async {
      await pumpApp(tester);
      expect(find.byType(SignInPage), findsOneWidget);
      expect(find.text('Pitch In'), findsOneWidget);
      expect(find.text('For organizers'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
    });

    testWidgets('Google button is a real, large-enough button', (tester) async {
      await pumpApp(tester);
      final button = find.widgetWithText(
        OutlinedButton,
        'Continue with Google',
      );
      expect(button, findsOneWidget);
      final size = tester.getSize(button);
      expect(size.height, greaterThanOrEqualTo(44));
      expect(
        tester.getSemantics(button),
        matchesSemantics(
          label: 'Continue with Google',
          isButton: true,
          isEnabled: true,
          hasEnabledState: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
    });

    testWidgets('first sign-in goes to setup', (tester) async {
      await pumpApp(tester, hasGroup: false);
      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();
      expect(find.text('Set up your group'), findsOneWidget);
    });

    testWidgets('returning organizer goes to Games', (tester) async {
      await pumpApp(tester, hasGroup: true);
      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.textContaining('Main.dc.html'), findsOneWidget);
    });

    testWidgets('a failure shows a snackbar; cancelling does not', (
      tester,
    ) async {
      final auth = await pumpApp(tester);

      auth.nextFailure = const AuthFailure(AuthFailureKind.cancelled);
      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);

      auth.nextFailure = const AuthFailure(AuthFailureKind.network);
      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();
      expect(
        find.text(const AuthFailure(AuthFailureKind.network).message),
        findsOneWidget,
      );
      expect(find.byType(SignInPage), findsOneWidget);
    });
  });

  group('Signed in', () {
    testWidgets('restored session skips sign-in', (tester) async {
      await pumpApp(tester, userId: 'u1');
      expect(find.byType(SignInPage), findsNothing);
      expect(find.byType(NavigationBar), findsOneWidget);
    });

    testWidgets('bottom nav switches between the three tabs', (tester) async {
      await pumpApp(tester, userId: 'u1');
      await tester.tap(find.text('Players'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Players.dc.html'), findsOneWidget);

      await tester.tap(find.text('Group'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Group.dc.html'), findsOneWidget);
    });

    testWidgets('game details is full screen over the shell', (tester) async {
      await pumpApp(tester, userId: 'u1', initialLocation: Routes.game('g1'));
      expect(find.textContaining('Game.dc.html'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    });
  });

  testWidgets('join link opens for players without signing in', (tester) async {
    await pumpApp(tester, initialLocation: Routes.join('abc'));
    expect(find.text('Join game'), findsOneWidget);
    expect(find.byType(SignInPage), findsNothing);
  });
}
