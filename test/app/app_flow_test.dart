import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pitch_in/app/app.dart';
import 'package:pitch_in/app/router/routes.dart';
import 'package:pitch_in/features/auth/domain/auth_failure.dart';
import 'package:pitch_in/features/auth/domain/organizer_repository.dart';
import 'package:pitch_in/core/widgets/labeled_text_field.dart';
import 'package:pitch_in/features/auth/presentation/sign_in_page.dart';
import 'package:pitch_in/features/games/domain/game.dart';

import '../helpers/fakes.dart';
import '../helpers/game_builders.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  late FakeOrganizerRepository organizer;
  late FakeGamesRepository gamesRepo;
  late FakeShareService share;

  Future<FakeAuthRepository> pumpApp(
    WidgetTester tester, {
    String? userId,
    bool hasGroup = true,
    String initialLocation = Routes.splash,
    List<Game>? games,
  }) async {
    final auth = FakeAuthRepository(initialUserId: userId);
    organizer = FakeOrganizerRepository(hasGroupResult: hasGroup);
    gamesRepo = FakeGamesRepository(games);
    share = FakeShareService();
    await tester.pumpWidget(
      PitchInApp(
        authRepository: auth,
        organizerRepository: organizer,
        groupRepository: FakeGroupRepository(),
        gamesRepository: gamesRepo,
        shareService: share,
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
      expect(find.text('One last thing'), findsOneWidget);
    });

    testWidgets('returning organizer goes to Games', (tester) async {
      await pumpApp(tester, hasGroup: true);
      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('No game coming up'), findsOneWidget);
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

  group('First-time setup', () {
    Finder field(String label) => find.descendant(
      of: find.byWidgetPredicate(
        (w) => w is LabeledTextField && w.label == label,
      ),
      matching: find.byType(EditableText),
    );

    Future<void> openSetup(WidgetTester tester) async {
      // The mockup's phone size, so the whole form is built on screen.
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpApp(tester, userId: 'u1', hasGroup: false);
      expect(find.text('One last thing'), findsOneWidget);
    }

    testWidgets('shows the Google account and pre-fills the name', (
      tester,
    ) async {
      await openSetup(tester);
      expect(find.text('Signed in with Google'), findsOneWidget);
      expect(find.text('organizer@example.com'), findsOneWidget);
      expect(find.text('K'), findsOneWidget); // avatar initial
      expect(
        tester.widget<EditableText>(field('Your name')).controller.text,
        'Karthik Dileep',
      );
    });

    testWidgets('shows field errors only after tapping Let\'s play', (
      tester,
    ) async {
      await openSetup(tester);
      expect(find.text('Enter your phone number'), findsNothing);
      await tester.tap(find.text("Let's play"));
      await tester.pumpAndSettle();
      expect(find.text('Enter your phone number'), findsOneWidget);
      expect(find.text('Enter a group name'), findsOneWidget);
      expect(organizer.createCalls, isEmpty);
    });

    testWidgets('creating the group opens Games', (tester) async {
      await openSetup(tester);
      await tester.enterText(field('Phone number'), '98765 43210');
      await tester.enterText(field('Name your group'), 'Sunday Ballers');
      await tester.tap(find.text("Let's play"));
      await tester.pumpAndSettle();

      expect(organizer.createCalls.single.phone, '+919876543210');
      expect(organizer.createCalls.single.name, 'Karthik Dileep');
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('No game coming up'), findsOneWidget);
    });

    testWidgets('keyboard Done on the last field submits', (tester) async {
      await openSetup(tester);
      await tester.enterText(field('Phone number'), '9876543210');
      await tester.enterText(field('Name your group'), 'Sunday Ballers');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(organizer.createCalls, hasLength(1));
      expect(find.byType(NavigationBar), findsOneWidget);
    });

    testWidgets('a server failure shows a snackbar and stays on setup', (
      tester,
    ) async {
      await openSetup(tester);
      organizer.createFailure = const SetupFailure(SetupFailureKind.unknown);
      await tester.enterText(field('Phone number'), '9876543210');
      await tester.enterText(field('Name your group'), 'Sunday Ballers');
      await tester.tap(find.text("Let's play"));
      await tester.pumpAndSettle();
      expect(
        find.text(const SetupFailure(SetupFailureKind.unknown).message),
        findsOneWidget,
      );
      expect(find.text('One last thing'), findsOneWidget);
    });

    testWidgets('"Not you? Sign out" returns to sign-in', (tester) async {
      await openSetup(tester);
      final link = find.text('Not you? Sign out');
      expect(
        tester
            .getSize(find.ancestor(of: link, matching: find.byType(TextButton)))
            .height,
        greaterThanOrEqualTo(44),
      );
      await tester.tap(link);
      await tester.pumpAndSettle();
      expect(find.byType(SignInPage), findsOneWidget);
    });
  });

  group('Games tab', () {
    Future<void> openHome(WidgetTester tester, List<Game> games) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpApp(tester, userId: 'u1', games: games);
    }

    final soon = DateTime.now().add(const Duration(days: 2));

    testWidgets('greets the organizer by first name', (tester) async {
      await openHome(tester, []);
      expect(find.textContaining(', Karthik'), findsOneWidget);
      expect(find.text('Pitch In'), findsOneWidget);
      expect(find.text('New game'), findsOneWidget);
    });

    testWidgets('empty state offers to create a game', (tester) async {
      await openHome(tester, []);
      await tester.tap(find.text('Create a game'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Create.dc.html'), findsOneWidget);
    });

    testWidgets('next game shows slots, backups, share and payments', (
      tester,
    ) async {
      await openHome(tester, [game(at: soon, people: mockupPeople())]);
      expect(find.text('NEXT GAME'), findsOneWidget);
      expect(find.text('Kickers Arena · 7-a-side'), findsOneWidget);
      expect(find.text('₹200 each'), findsOneWidget);
      expect(find.text('12 of 14 slots filled'), findsOneWidget);
      expect(find.text('2 backups'), findsOneWidget);
      expect(find.text('4 unpaid'), findsOneWidget);
      expect(find.text('₹1,600 of ₹2,400 collected'), findsOneWidget);
    });

    testWidgets('Share link without JOIN_BASE_URL explains why', (
      tester,
    ) async {
      // Tests run without --dart-define, so JOIN_BASE_URL is empty.
      await openHome(tester, [game(at: soon)]);
      await tester.tap(find.text('Share link'));
      await tester.pump();
      expect(find.textContaining('JOIN_BASE_URL'), findsOneWidget);
      expect(share.shared, isEmpty);
    });

    testWidgets('Make teams and Payments open their screens', (tester) async {
      await openHome(tester, [game(at: soon, people: mockupPeople())]);
      await tester.tap(find.text('Make teams'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Teams.dc.html'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Payments'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Game.dc.html'), findsOneWidget);
    });

    testWidgets('past games show score and payment chips', (tester) async {
      final past = DateTime.now().subtract(const Duration(days: 7));
      await openHome(tester, [
        game(
          id: 'a',
          at: past,
          status: GameStatus.settled,
          result: const GameResult(scoreA: 5, scoreB: 4),
        ),
        game(
          id: 'b',
          at: past.subtract(const Duration(days: 7)),
          people: [
            part(),
            part(pay: PaymentStatus.confirmed),
          ],
          result: const GameResult(scoreA: 3, scoreB: 3),
        ),
      ]);
      expect(find.text('PAST GAMES'), findsOneWidget);
      expect(find.text('Blue 5 – 4 White'), findsOneWidget);
      expect(find.text('Settled'), findsOneWidget);
      expect(find.text('1 unpaid'), findsOneWidget);
    });

    testWidgets('updates live when a player joins', (tester) async {
      final g = game(at: soon, people: [part()]);
      await openHome(tester, [g]);
      expect(find.text('1 of 14 slots filled'), findsOneWidget);

      gamesRepo.games = [
        game(at: soon, people: [part(), part()]),
      ];
      gamesRepo.emitChange();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('2 of 14 slots filled'), findsOneWidget);
    });
  });

  testWidgets('join link opens for players without signing in', (tester) async {
    await pumpApp(tester, initialLocation: Routes.join('abc'));
    expect(find.text('Join game'), findsOneWidget);
    expect(find.byType(SignInPage), findsNothing);
  });
}
