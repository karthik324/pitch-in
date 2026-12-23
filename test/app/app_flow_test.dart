import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_in/core/config/env.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pitch_in/app/app.dart';
import 'package:pitch_in/app/router/routes.dart';
import 'package:pitch_in/features/auth/domain/auth_failure.dart';
import 'package:pitch_in/features/auth/domain/organizer_repository.dart';
import 'package:pitch_in/core/widgets/labeled_text_field.dart';
import 'package:pitch_in/features/auth/presentation/sign_in_page.dart';
import 'package:pitch_in/features/games/domain/game.dart';

import '../helpers/fakes.dart';
import '../helpers/game_builders.dart';
import '../helpers/players_fakes.dart';
import '../helpers/teams_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  late FakeOrganizerRepository organizer;
  late FakeGamesRepository gamesRepo;
  late FakeShareService share;
  late FakeClipboardService clipboard;
  late FakeGameDetailsRepository detailsRepo;
  late FakeLinkLauncher launcher;

  Future<FakeAuthRepository> pumpApp(
    WidgetTester tester, {
    String? userId,
    bool hasGroup = true,
    String initialLocation = Routes.splash,
    List<Game>? games,
    Game? detailsGame,
  }) async {
    final auth = FakeAuthRepository(initialUserId: userId);
    organizer = FakeOrganizerRepository(hasGroupResult: hasGroup);
    gamesRepo = FakeGamesRepository(games);
    share = FakeShareService();
    clipboard = FakeClipboardService();
    detailsRepo = FakeGameDetailsRepository(detailsGame);
    launcher = FakeLinkLauncher();
    await tester.pumpWidget(
      PitchInApp(
        authRepository: auth,
        organizerRepository: organizer,
        groupRepository: FakeGroupRepository(),
        gamesRepository: gamesRepo,
        shareService: share,
        clipboardService: clipboard,
        gameDetailsRepository: detailsRepo,
        teamsRepository: FakeTeamsRepository(teamsData([rp('a'), rp('b')])),
        playersRepository: FakePlayersRepository([gp('Arjun', rating: 8)]),
        linkLauncher: launcher,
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

    testWidgets('the Terms and Privacy Policy links open in the browser', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(find.text('Terms'));
      await tester.tap(find.text('Privacy Policy'));
      await tester.pumpAndSettle();
      expect(launcher.urls, [Env.termsUrl, Env.privacyUrl]);
      final link = tester.getSize(
        find.ancestor(
          of: find.text('Privacy Policy'),
          matching: find.byType(TextButton),
        ),
      );
      expect(link.height, greaterThanOrEqualTo(44));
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
    testWidgets('status bar icons: light on sign-in, dark in the app', (
      tester,
    ) async {
      SystemUiOverlayStyle? styleAtTop() => tester
          .binding
          .renderViews
          .first
          .debugLayer!
          .find<SystemUiOverlayStyle>(const Offset(20, 5));
      final auth = await pumpApp(tester);
      expect(styleAtTop()?.statusBarIconBrightness, Brightness.light);
      auth.emitUser('u1');
      await tester.pumpAndSettle();
      expect(find.byType(SignInPage), findsNothing);
      expect(styleAtTop()?.statusBarIconBrightness, Brightness.dark);
    });

    testWidgets('restored session skips sign-in', (tester) async {
      await pumpApp(tester, userId: 'u1');
      expect(find.byType(SignInPage), findsNothing);
      expect(find.byType(NavigationBar), findsOneWidget);
    });

    testWidgets('bottom nav switches between the three tabs', (tester) async {
      await pumpApp(tester, userId: 'u1');
      await tester.tap(find.text('Players').last);
      await tester.pumpAndSettle();
      expect(
        find.text('Ratings are private. Only you can see them.'),
        findsOneWidget,
      );
      expect(find.text('Arjun'), findsOneWidget);

      await tester.tap(find.text('Group'));
      await tester.pumpAndSettle();
      expect(find.text('GAME DEFAULTS'), findsOneWidget);
      expect(find.text('Sunday Ballers'), findsOneWidget);
    });

    testWidgets('Group → Sign out asks first, then goes to sign in', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpApp(tester, userId: 'u1');
      await tester.tap(find.text('Group'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(OutlinedButton, 'Sign out'));
      await tester.pumpAndSettle();
      expect(find.text('Sign out?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(SignInPage), findsNothing);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Sign out'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Sign out'));
      await tester.pumpAndSettle();
      expect(find.byType(SignInPage), findsOneWidget);
    });

    group('Group → Delete account', () {
      Future<FakeAuthRepository> openDialog(WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final auth = await pumpApp(tester, userId: 'u1');
        await tester.tap(find.text('Group'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(find.text('Delete account'), 200);
        // Clear of the bottom navigation bar.
        await tester.drag(find.byType(Scrollable).last, const Offset(0, -300));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete account'));
        await tester.pumpAndSettle();
        expect(find.text('Delete your account?'), findsOneWidget);
        return auth;
      }

      Finder deleteButton() =>
          find.widgetWithText(TextButton, 'Delete account');

      testWidgets('says what goes; only deletes once DELETE is typed', (
        tester,
      ) async {
        final auth = await openDialog(tester);
        expect(
          find.textContaining('Sunday Ballers, with its 0 players'),
          findsOneWidget,
        );
        expect(tester.widget<TextButton>(deleteButton()).onPressed, isNull);
        await tester.enterText(find.byType(TextField), 'delet');
        await tester.pump();
        expect(tester.widget<TextButton>(deleteButton()).onPressed, isNull);
        await tester.enterText(find.byType(TextField), 'delete ');
        await tester.pump();
        expect(tester.widget<TextButton>(deleteButton()).onPressed, isNotNull);

        await tester.tap(deleteButton());
        await tester.pumpAndSettle();
        expect(auth.deleteCalls, 1);
        expect(find.byType(SignInPage), findsOneWidget);
        expect(find.text('Delete your account?'), findsNothing);
        expect(find.text('Account deleted'), findsOneWidget);
      });

      testWidgets('finishing after sign-in shows does not pop it', (
        tester,
      ) async {
        final auth = await openDialog(tester);
        final gate = auth.afterSignOutGate = Completer<void>();
        await tester.enterText(find.byType(TextField), 'DELETE');
        await tester.pump();
        await tester.tap(deleteButton());
        // The router swaps to sign-in (taking the dialog) before the delete
        // call returns.
        // Finish mid-transition, while the dialog is still animating out.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.byType(SignInPage), findsOneWidget);
        gate.complete();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(SignInPage), findsOneWidget);
        expect(find.text('Delete your account?'), findsNothing);
        expect(find.text('Account deleted'), findsOneWidget);
      });

      testWidgets('cancel deletes nothing', (tester) async {
        final auth = await openDialog(tester);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(auth.deleteCalls, 0);
        expect(find.byType(SignInPage), findsNothing);
        expect(find.text('Delete account'), findsOneWidget);
      });

      testWidgets('a failure keeps the dialog open with a message', (
        tester,
      ) async {
        final auth = await openDialog(tester);
        auth.deleteFailure = const AuthFailure(AuthFailureKind.network);
        await tester.enterText(find.byType(TextField), 'DELETE');
        await tester.pump();
        await tester.tap(deleteButton());
        await tester.pumpAndSettle();
        expect(find.text('Delete your account?'), findsOneWidget);
        expect(
          find.text("Couldn't delete. Check your connection and try again."),
          findsOneWidget,
        );
        expect(find.byType(SignInPage), findsNothing);

        // Trying again works.
        await tester.tap(deleteButton());
        await tester.pumpAndSettle();
        expect(auth.deleteCalls, 2);
        expect(find.byType(SignInPage), findsOneWidget);
      });
    });

    testWidgets('game details is full screen over the shell', (tester) async {
      await pumpApp(
        tester,
        userId: 'u1',
        initialLocation: Routes.game('g1'),
        detailsGame: game(at: DateTime.now().add(const Duration(days: 2))),
      );
      expect(find.text('CONFIRMED · 0/14'), findsOneWidget);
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
      expect(find.text('Create & copy join link'), findsOneWidget);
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
      expect(find.text('Balanced teams'), findsOneWidget);
      // The teams fake has 2 players.
      expect(find.textContaining('at least 4 players'), findsOneWidget);

      await tester.tap(find.byTooltip('Back to game'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Payments'));
      await tester.pumpAndSettle();
      // Unknown to the details fake → the not-found message on that screen.
      expect(find.text("This game doesn't exist anymore."), findsOneWidget);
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

  group('New game', () {
    Finder field(String label) => find.descendant(
      of: find.byWidgetPredicate(
        (w) => w is LabeledTextField && w.label == label,
      ),
      matching: find.byType(EditableText),
    );

    Future<void> openNewGame(WidgetTester tester, List<Game> games) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpApp(tester, userId: 'u1', games: games);
      await tester.tap(find.text('New game'));
      await tester.pumpAndSettle();
      expect(find.text('Create & copy join link'), findsOneWidget);
    }

    // A past Sunday game, so the form pre-fills a future Sunday kickoff.
    final lastSunday = () {
      var d = DateTime.now().subtract(const Duration(days: 1));
      while (d.weekday != DateTime.sunday) {
        d = d.subtract(const Duration(days: 1));
      }
      return DateTime(d.year, d.month, d.day, 7);
    }();

    testWidgets('pre-fills from the last game and creates a new one', (
      tester,
    ) async {
      await openNewGame(tester, [
        game(id: 'old', at: lastSunday, turf: 'Kickers', totalCost: 280000),
      ]);
      expect(
        tester.widget<EditableText>(field('Turf')).controller.text,
        'Kickers',
      );
      expect(
        tester
            .widget<EditableText>(field('Total booking cost'))
            .controller
            .text,
        '2,800',
      );
      expect(find.text('₹200'), findsOneWidget);
      expect(find.text('7:00 AM'), findsOneWidget);

      // 8v8 → 16 slots → ₹175 each.
      await tester.tap(find.text('8v8'));
      await tester.pump();
      expect(find.text('₹175'), findsOneWidget);

      await tester.tap(find.text('Create & copy join link'));
      await tester.pumpAndSettle();

      expect(gamesRepo.created.single.slots, 16);
      expect(gamesRepo.created.single.dateTime.weekday, DateTime.sunday);
      // Back on the Games tab, which shows the new game.
      expect(find.text('NEXT GAME'), findsOneWidget);
      expect(find.text('Kickers · 8-a-side'), findsOneWidget);
      // Tests have no JOIN_BASE_URL, so nothing to copy yet.
      expect(find.textContaining('Game created'), findsOneWidget);
    });

    testWidgets('share updates as the cost is typed, rounded up', (
      tester,
    ) async {
      await openNewGame(tester, []);
      expect(find.text('₹–'), findsOneWidget);
      await tester.tap(find.text('6v6')); // 12 slots
      await tester.enterText(field('Total booking cost'), '2800');
      await tester.pump();
      expect(
        tester
            .widget<EditableText>(field('Total booking cost'))
            .controller
            .text,
        '2,800',
      );
      expect(find.text('₹234'), findsOneWidget);
      expect(find.textContaining('rounded up'), findsOneWidget);
    });

    testWidgets('a blank form shows what is missing', (tester) async {
      await openNewGame(tester, []);
      await tester.tap(find.text('Create & copy join link'));
      await tester.pumpAndSettle();
      expect(find.text('Enter the turf'), findsOneWidget);
      expect(find.text('Pick a date'), findsWidgets);
      expect(find.text('Enter what you paid'), findsOneWidget);
      expect(gamesRepo.createIds, isEmpty);
    });

    testWidgets('closing with changes asks before discarding', (tester) async {
      await openNewGame(tester, []);
      await tester.enterText(field('Turf'), 'Kickers');
      await tester.pump();
      await tester.tap(find.byTooltip('Cancel and go back'));
      await tester.pumpAndSettle();
      expect(find.text('Discard this game?'), findsOneWidget);

      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(find.text('Create & copy join link'), findsOneWidget);

      await tester.tap(find.byTooltip('Cancel and go back'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.text('No game coming up'), findsOneWidget);
      expect(gamesRepo.createIds, isEmpty);
    });

    testWidgets('closing an untouched form leaves without asking', (
      tester,
    ) async {
      await openNewGame(tester, []);
      await tester.tap(find.byTooltip('Cancel and go back'));
      await tester.pumpAndSettle();
      expect(find.text('Discard this game?'), findsNothing);
      expect(find.text('No game coming up'), findsOneWidget);
    });
  });

  group('Game details', () {
    final kickoff = DateTime.now().add(const Duration(days: 2));

    // The mockup's game: Sanjay claimed, Arjun came from the backups after
    // Rahul's late dropout, two more backups waiting.
    Game mockupGame({bool openSlot = false}) {
      final arjun = part(
        id: 'arjun',
        name: 'Arjun',
        position: Position.fwd,
        phone: '+919800000002',
      );
      return game(
        id: 'g1',
        at: kickoff,
        people: [
          part(
            name: 'Karthik',
            position: Position.mid,
            organizer: true,
            pay: PaymentStatus.confirmed,
          ),
          arjun,
          part(
            name: 'Vishnu',
            position: Position.gk,
            pay: PaymentStatus.confirmed,
          ),
          part(
            id: 'sanjay',
            name: 'Sanjay',
            position: Position.def,
            pay: PaymentStatus.claimed,
            phone: '+919800000004',
          ),
          part(
            name: 'Rahul',
            position: Position.mid,
            state: openSlot
                ? ParticipationState.dropped
                : ParticipationState.replaced,
            pay: openSlot ? PaymentStatus.unpaid : PaymentStatus.notOwed,
            late: true,
            droppedAt: kickoff.subtract(const Duration(hours: 8, minutes: 5)),
            replacedBy: openSlot ? null : arjun.playerId,
            replacedByName: openSlot ? null : 'Arjun',
          ),
          part(
            name: 'Nikhil',
            position: Position.mid,
            role: ParticipationRole.backup,
            backupOrder: 1,
            pay: PaymentStatus.notOwed,
            phone: '+919800000006',
          ),
          part(
            name: 'Faiz',
            position: Position.def,
            role: ParticipationRole.backup,
            backupOrder: 2,
            pay: PaymentStatus.notOwed,
          ),
        ],
      );
    }

    Future<void> openDetails(WidgetTester tester, Game g) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpApp(
        tester,
        userId: 'u1',
        initialLocation: Routes.game(g.id),
        detailsGame: g,
      );
    }

    testWidgets('before kickoff the footer still says Make teams', (
      tester,
    ) async {
      await openDetails(
        tester,
        game(at: DateTime.now().add(const Duration(hours: 5))),
      );
      expect(find.text('Make teams'), findsOneWidget);
      expect(find.text('Enter result'), findsNothing);
    });

    testWidgets('after kickoff: enter, edit and remove the result', (
      tester,
    ) async {
      await openDetails(
        tester,
        game(
          at: DateTime.now().subtract(const Duration(hours: 2)),
          status: GameStatus.teamsMade,
          hasTeams: true,
        ),
      );
      expect(find.text('Make teams'), findsNothing);
      await tester.tap(find.text('Enter result'));
      await tester.pumpAndSettle();
      expect(
        find.text('Updates everyone’s results-based rating.'),
        findsOneWidget,
      );
      expect(find.byTooltip('One less for Blue'), findsOneWidget);
      // Can't go below zero.
      expect(
        tester
            .widget<IconButton>(
              find.widgetWithIcon(IconButton, LucideIcons.minus).first,
            )
            .onPressed,
        isNull,
      );
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byTooltip('One more for Blue'));
      }
      await tester.tap(find.byTooltip('One more for White'));
      await tester.tap(find.byTooltip('One more for White'));
      await tester.pump();
      await tester.tap(find.text('Save result'));
      await tester.pumpAndSettle();

      expect(detailsRepo.results, [(3, 2)]);
      expect(detailsRepo.game!.status, GameStatus.played);
      expect(find.text('Result saved'), findsOneWidget);
      expect(find.text('3 – 2'), findsOneWidget);
      expect(find.text('Blue won'), findsOneWidget);

      // Edit (once the snackbar is gone): the sheet opens on the saved score.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit result'));
      await tester.pumpAndSettle();
      expect(find.text('3'), findsOneWidget);
      await tester.tap(find.byTooltip('One less for Blue'));
      await tester.pump();
      await tester.tap(find.text('Save result'));
      await tester.pumpAndSettle();
      expect(detailsRepo.results.last, (2, 2));
      expect(find.text('Draw'), findsOneWidget);

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit result'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove result'));
      await tester.pumpAndSettle();
      expect(detailsRepo.results.last, isNull);
      expect(detailsRepo.game!.status, GameStatus.teamsMade);
      expect(find.text('Enter result'), findsOneWidget);
      expect(find.text('2 – 2'), findsNothing);
    });

    testWidgets('result without saved teams: recorded, ratings unchanged', (
      tester,
    ) async {
      await openDetails(
        tester,
        game(at: DateTime.now().subtract(const Duration(hours: 2))),
      );
      await tester.tap(find.text('Enter result'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('No teams were saved for this game'),
        findsOneWidget,
      );
    });

    testWidgets('a failed save keeps the sheet open with a message', (
      tester,
    ) async {
      await openDetails(
        tester,
        game(at: DateTime.now().subtract(const Duration(hours: 2))),
      );
      detailsRepo.writeError = Exception('offline');
      await tester.tap(find.text('Enter result'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save result'));
      await tester.pumpAndSettle();
      expect(
        find.text("Couldn't save. Check your connection."),
        findsOneWidget,
      );
      expect(find.text('Save result'), findsOneWidget);
    });

    testWidgets('players tab matches the mockup', (tester) async {
      await openDetails(tester, mockupGame());
      expect(find.text('Kickers Arena · ₹2,800 · ₹200 each'), findsOneWidget);
      expect(find.text('CONFIRMED · 4/14'), findsOneWidget);
      expect(find.text('2 paid'), findsOneWidget);
      expect(find.text('MID · Organizer'), findsOneWidget);
      expect(find.text('FWD · from backups'), findsOneWidget);
      expect(find.text('Confirm paid'), findsOneWidget);
      expect(find.text('Unpaid'), findsOneWidget);
      expect(find.text('MID · next in line'), findsOneWidget);
      expect(find.text('Swap in'), findsNothing); // no open slot
      expect(
        find.textContaining(
          'late dropout (8 h before kickoff) · replaced by Arjun',
        ),
        findsOneWidget,
      );
    });

    testWidgets('Confirm paid marks the claim as paid', (tester) async {
      await openDetails(tester, mockupGame());
      await tester.tap(find.text('Confirm paid'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm paid'), findsNothing);
      expect(find.text('3 paid'), findsOneWidget);
    });

    testWidgets('Swap in → sheet → Notify and Copy for group', (tester) async {
      await openDetails(tester, mockupGame(openSlot: true));
      expect(find.text('Swap in'), findsNWidgets(2));
      expect(find.textContaining('slot open, owes ₹200'), findsOneWidget);

      await tester.tap(find.text('Swap in').first);
      await tester.pumpAndSettle();
      expect(find.text('Nikhil is in'), findsOneWidget);

      await tester.tap(find.text('Notify Nikhil'));
      await tester.pumpAndSettle();
      expect(launcher.opened.single.phone, '+919800000006');
      expect(launcher.opened.single.text, startsWith("You're in for"));
      expect(find.text('Swap in'), findsNothing);
      expect(find.text('CONFIRMED · 5/14'), findsOneWidget);
    });

    testWidgets('Copy reminder copies who still has to pay', (tester) async {
      await openDetails(tester, mockupGame());
      await tester.tap(find.text('Copy reminder'));
      await tester.pumpAndSettle();
      final msg = clipboard.copied.single;
      expect(msg, contains('• Arjun'));
      expect(msg, contains('• Sanjay')); // claimed but not confirmed yet
      expect(msg, isNot(contains('Vishnu')));
      expect(find.textContaining('Reminder copied'), findsOneWidget);
    });

    testWidgets('payments tab: waiting, unpaid, paid; Mark paid', (
      tester,
    ) async {
      await openDetails(tester, mockupGame());
      await tester.tap(find.text('Payments'));
      await tester.pumpAndSettle();
      expect(find.text('₹400'), findsOneWidget);
      expect(find.text('of ₹800 collected'), findsOneWidget);
      expect(find.text('WAITING TO CONFIRM'), findsOneWidget);
      expect(find.text('UNPAID'), findsOneWidget);
      expect(find.text('PAID'), findsOneWidget);

      await tester.tap(find.text('Mark paid'));
      await tester.pumpAndSettle();
      expect(find.text('UNPAID'), findsNothing);
      expect(find.text('₹600'), findsOneWidget);
    });

    testWidgets('row sheet: WhatsApp and Drop out with confirmation', (
      tester,
    ) async {
      await openDetails(tester, mockupGame());
      await tester.tap(find.text('Sanjay'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm paid'), findsWidgets);
      expect(find.text('WhatsApp Sanjay'), findsOneWidget);

      await tester.tap(find.text('Drop out'));
      await tester.pumpAndSettle();
      expect(find.text('Drop Sanjay out?'), findsOneWidget);
      expect(find.textContaining('until you swap in a backup'), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Drop out'));
      await tester.pumpAndSettle();
      expect(find.text('Swap in'), findsNWidgets(2)); // now there's a slot
      expect(find.textContaining('Sanjay dropped out'), findsOneWidget);
    });

    testWidgets('all paid: reminder turns into "All paid"', (tester) async {
      await openDetails(
        tester,
        game(
          id: 'g1',
          at: kickoff,
          people: [part(name: 'A', pay: PaymentStatus.confirmed)],
        ),
      );
      expect(find.text('All paid'), findsOneWidget);
      expect(find.text('Copy reminder'), findsNothing);
    });
  });
}
