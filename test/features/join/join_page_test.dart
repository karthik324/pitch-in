import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_in/core/config/env.dart';
import 'package:pitch_in/core/sharing/link_launcher.dart';
import 'package:pitch_in/core/widgets/labeled_text_field.dart';
import 'package:pitch_in/features/games/domain/game.dart';
import 'package:pitch_in/features/join/domain/device_identity.dart';
import 'package:pitch_in/features/join/domain/join_repository.dart';
import 'package:pitch_in/features/join/join_app.dart';

import '../../helpers/fakes.dart';
import '../../helpers/join_fakes.dart';

const rohan = SavedPlayer(
  name: 'Rohan',
  phone: '+919876543210',
  position: Position.fwd,
);

FakeEntry mine({
  ParticipationRole role = ParticipationRole.confirmed,
  ParticipationState state = ParticipationState.active,
  PaymentStatus? pay,
  int? backupOrder,
}) => FakeEntry(
  id: 'me',
  name: 'Rohan',
  phone: rohan.phone,
  position: Position.fwd,
  role: role,
  state: state,
  pay: pay,
  backupOrder: backupOrder,
);

Future<void> pumpJoin(
  WidgetTester tester,
  FakeJoinRepository repo, {
  SavedPlayer? saved,
  String location = '/join/$kGameId',
  double height = 1600,
  LinkLauncher? launcher,
}) async {
  tester.view.physicalSize = Size(390, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    JoinApp(
      repository: repo,
      identity: FakeDeviceIdentity(saved),
      initialLocation: location,
      clock: () => DateTime(2026, 12, 10, 12),
      linkLauncher: launcher ?? FakeLinkLauncher(),
    ),
  );
  await tester.pumpAndSettle();
}

Finder field(String label) => find.descendant(
  of: find.byWidgetPredicate((w) => w is LabeledTextField && w.label == label),
  matching: find.byType(TextField),
);

void main() {
  testWidgets('first visit matches the mockup', (tester) async {
    final repo = FakeJoinRepository(entries: players(13));
    await pumpJoin(tester, repo, height: 844);

    expect(find.text('Karthik invited you to play'), findsOneWidget);
    expect(find.text('Sat · 8:00 PM'), findsOneWidget);
    expect(find.text('Machaxi · 8-a-side'), findsOneWidget);
    expect(find.text('₹188'), findsOneWidget);
    expect(find.text('your share'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('slots left'), findsOneWidget);
    expect(find.text('Only the organizer sees this.'), findsOneWidget);
    for (final p in ['GK', 'DEF', 'MID', 'FWD']) {
      expect(find.widgetWithText(OutlinedButton, p), findsOneWidget);
    }
    expect(find.text("I'm in"), findsOneWidget);
    expect(find.text("I've paid ₹188"), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('links to the Privacy Policy and Terms', (tester) async {
    final launcher = FakeLinkLauncher();
    await pumpJoin(
      tester,
      FakeJoinRepository(entries: players(3)),
      launcher: launcher,
    );
    await tester.ensureVisible(find.text('Privacy Policy'));
    await tester.tap(find.text('Privacy Policy'));
    await tester.tap(find.text('Terms'));
    await tester.pumpAndSettle();
    expect(launcher.urls, [Env.privacyUrl, Env.termsUrl]);
  });

  testWidgets('joining from the form shows "You\'re in"', (tester) async {
    final repo = FakeJoinRepository(entries: players(3));
    await pumpJoin(tester, repo);

    await tester.tap(find.text("I'm in"));
    await tester.pumpAndSettle();
    expect(find.text('Enter your name'), findsOneWidget);
    expect(find.text('Pick a position'), findsOneWidget);

    await tester.enterText(field('Your name'), 'Rohan');
    await tester.enterText(field('Phone number'), '98765 43210');
    await tester.tap(find.text('DEF'));
    await tester.tap(find.text("I'm in"));
    await tester.pumpAndSettle();

    expect(repo.calls, ['join Rohan +919876543210 DEF']);
    expect(find.text("You're in"), findsOneWidget);
    expect(find.text('DEF · Rohan'), findsOneWidget);
    expect(find.text("I've paid ₹188"), findsOneWidget);
    expect(find.text("Can't make it? Drop out"), findsOneWidget);
    expect(find.text('DEF · you'), findsOneWidget);
    expect(find.text('4/16'), findsOneWidget);
  });

  testWidgets('a full game offers the backup list', (tester) async {
    final repo = FakeJoinRepository(slots: 10, entries: players(10));
    await pumpJoin(tester, repo, saved: rohan);

    expect(find.text('Join as backup'), findsOneWidget);
    expect(find.textContaining('All slots are taken'), findsOneWidget);
    // Pre-filled from the device.
    expect(find.text('Rohan'), findsOneWidget);

    await tester.tap(find.text('Join as backup'));
    await tester.pumpAndSettle();
    expect(find.text("You're backup #1"), findsOneWidget);
    expect(find.textContaining('Karthik will let you know'), findsOneWidget);
    expect(find.text("I've paid ₹188"), findsNothing);
    expect(find.text('Leave the backup list'), findsOneWidget);
    expect(find.text('BACKUPS'), findsOneWidget);
  });

  testWidgets("I've paid waits for the organizer, then shows paid", (
    tester,
  ) async {
    final repo = FakeJoinRepository(entries: [...players(3), mine()]);
    await pumpJoin(tester, repo, saved: rohan);

    await tester.tap(find.text("I've paid ₹188"));
    await tester.pumpAndSettle();
    expect(repo.calls, ['claim +919876543210']);
    expect(find.text('Paid · waiting for Karthik to confirm'), findsOneWidget);

    // The organizer confirms; the page updates live.
    repo.entries.last.pay = PaymentStatus.confirmed;
    repo.pushChange();
    await tester.pumpAndSettle();
    expect(find.text('Paid ₹188'), findsOneWidget);
  });

  testWidgets('dropping out explains what the player owes', (tester) async {
    final repo = FakeJoinRepository(entries: [...players(3), mine()]);
    await pumpJoin(tester, repo, saved: rohan);

    await tester.tap(find.text("Can't make it? Drop out"));
    await tester.pumpAndSettle();
    expect(find.textContaining("You'll still owe ₹188"), findsOneWidget);

    await tester.tap(find.text('Stay in'));
    await tester.pumpAndSettle();
    expect(repo.calls, isEmpty);

    await tester.tap(find.text("Can't make it? Drop out"));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Drop out'));
    await tester.pumpAndSettle();

    expect(repo.calls, ['dropOut +919876543210']);
    expect(find.text('You dropped out'), findsOneWidget);
    expect(find.textContaining('You still owe ₹188'), findsOneWidget);
    expect(find.text("I've paid ₹188"), findsOneWidget);
    expect(find.text('Join again'), findsOneWidget);
  });

  testWidgets('"Not you?" clears the device', (tester) async {
    final repo = FakeJoinRepository(entries: [...players(3), mine()]);
    await pumpJoin(tester, repo, saved: rohan);

    await tester.tap(find.text('Not you?'));
    await tester.pumpAndSettle();
    expect(find.text("You're in"), findsNothing);
    expect(find.text("I'm in"), findsOneWidget);
    expect(
      tester.widget<TextField>(field('Your name')).controller!.text,
      isEmpty,
    );
  });

  testWidgets('after kickoff the list is locked but paying still works', (
    tester,
  ) async {
    final repo = FakeJoinRepository(
      kickoff: DateTime(2026, 12, 10, 8),
      entries: [...players(3), mine()],
    );
    await pumpJoin(tester, repo, saved: rohan);

    expect(
      find.text('This game has kicked off. The list is locked.'),
      findsOneWidget,
    );
    expect(find.text("I've paid ₹188"), findsOneWidget);
    expect(find.text("Can't make it? Drop out"), findsNothing);
  });

  testWidgets('a played game shows no form to newcomers', (tester) async {
    final repo = FakeJoinRepository(status: GameStatus.played);
    await pumpJoin(tester, repo);
    expect(
      find.text('This game has been played. The list is locked.'),
      findsOneWidget,
    );
    expect(find.text("I'm in"), findsNothing);
  });

  testWidgets('a server error shows a message', (tester) async {
    final repo = FakeJoinRepository();
    await pumpJoin(tester, repo, saved: rohan);
    repo.failNext = const JoinFailure(JoinFailureKind.closed);
    await tester.tap(find.text("I'm in"));
    await tester.pumpAndSettle();
    expect(
      find.text('This game has closed, so the list is locked.'),
      findsOneWidget,
    );
  });

  testWidgets('a malformed game link', (tester) async {
    await pumpJoin(tester, FakeJoinRepository(), location: '/join/nope');
    expect(find.text("This link doesn't work"), findsOneWidget);
  });

  testWidgets('the bare domain points to WhatsApp', (tester) async {
    await pumpJoin(tester, FakeJoinRepository(), location: '/');
    expect(find.text('Open your game link'), findsOneWidget);
  });

  testWidgets('position buttons are labelled for screen readers', (
    tester,
  ) async {
    await pumpJoin(tester, FakeJoinRepository());
    final handle = tester.ensureSemantics();
    expect(find.bySemanticsLabel('Goalkeeper'), findsOneWidget);
    expect(find.bySemanticsLabel('Forward'), findsOneWidget);
    handle.dispose();
  });
}
