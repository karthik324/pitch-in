import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_in/app/theme/app_theme.dart';
import 'package:pitch_in/core/config/env.dart';
import 'package:pitch_in/core/sharing/link_launcher.dart';
import 'package:pitch_in/features/auth/presentation/session/session_cubit.dart';
import 'package:pitch_in/features/games/data/game_mapper.dart';
import 'package:pitch_in/features/games/domain/new_game.dart';
import 'package:pitch_in/features/group/data/supabase_group_repository.dart';
import 'package:pitch_in/features/group/domain/group_repository.dart';
import 'package:pitch_in/features/group/domain/group_settings.dart';
import 'package:pitch_in/features/group/presentation/group_copy.dart';
import 'package:pitch_in/features/group/presentation/group_cubit.dart';
import 'package:pitch_in/features/group/presentation/group_page.dart';
import 'package:pitch_in/features/players/presentation/players_cubit.dart';

import '../../helpers/fakes.dart';
import '../../helpers/players_fakes.dart';

const machaxi = GroupDefaults(
  turf: 'Machaxi',
  weekday: DateTime.sunday,
  kickoff: Kickoff(7, 0),
  playersPerSide: 7,
  costRupees: 2800,
);

GroupSettings settings({GroupDefaults defaults = machaxi}) => GroupSettings(
  id: 'group-1',
  name: 'Sunday Ballers',
  playerCount: 16,
  defaults: defaults,
  myName: 'Karthik',
  myPhone: '+919876543210',
);

FakeGroupRepository repoWith([GroupSettings? s]) =>
    FakeGroupRepository()..settings = s ?? settings();

void main() {
  group('mapping', () {
    test('defaults go back to the row the way they came', () {
      final row = GameMapper.defaultsToRow(machaxi);
      expect(row, {
        'default_turf': 'Machaxi',
        'default_kickoff_day': 0, // Sunday in the database
        'default_kickoff_time': '07:00:00',
        'default_players_per_side': 7,
        'default_cost': 2800,
      });
      expect(GameMapper.defaultsFromRow(row), machaxi);

      const monday = GroupDefaults(
        weekday: DateTime.monday,
        kickoff: Kickoff(19, 5),
      );
      expect(GameMapper.defaultsToRow(monday)['default_kickoff_day'], 1);
      expect(
        GameMapper.defaultsToRow(monday)['default_kickoff_time'],
        '19:05:00',
      );
      expect(
        GameMapper.defaultsFromRow(GameMapper.defaultsToRow(monday)),
        monday,
      );
    });

    test('unset defaults become null, which clears them', () {
      final row = GameMapper.defaultsToRow(const GroupDefaults(turf: '  '));
      expect(row.values, everyElement(isNull));
      expect(row.keys, hasLength(5));
    });

    test('settings rows: name, player count, defaults, my profile', () {
      final s = GroupMapper.fromRows(
        {
          'id': 'g1',
          'name': 'Achappam',
          'default_turf': 'Machaxi',
          'default_kickoff_day': 6,
          'default_kickoff_time': '20:00:00',
          'default_players_per_side': 8,
          'default_cost': 3200.0,
          'players': [
            {'count': 18},
          ],
        },
        {'name': 'Karthik', 'phone': '+919876543210'},
      );
      expect(s.name, 'Achappam');
      expect(s.playerCount, 18);
      expect(s.defaults.weekday, DateTime.saturday);
      expect(s.defaults.kickoff, const Kickoff(20, 0));
      expect(s.defaults.costRupees, 3200);
      expect(s.myName, 'Karthik');
      expect(s.myPhone, '+919876543210');

      final empty = GroupMapper.fromRows({
        'id': 'g1',
        'name': 'New',
        'players': <Object>[],
      }, null);
      expect(empty.playerCount, 0);
      expect(empty.defaults.isEmpty, isTrue);
      expect(empty.myName, isNull);
    });
  });

  group('copy', () {
    test('defaults labels', () {
      expect(GroupCopy.kickoff(machaxi), 'Sun · 7:00 AM');
      expect(
        GroupCopy.kickoff(const GroupDefaults(weekday: DateTime.monday)),
        'Mon',
      );
      expect(
        GroupCopy.kickoff(const GroupDefaults(kickoff: Kickoff(20, 30))),
        '8:30 PM',
      );
      expect(GroupCopy.kickoff(const GroupDefaults()), isNull);
      expect(GroupCopy.format(machaxi), '7v7 · 14 slots');
      expect(GroupCopy.cost(machaxi), '₹2,800');
      expect(
        GroupCopy.cost(const GroupDefaults(costRupees: 100000)),
        '₹1,00,000',
      );
    });

    test('weekdays', () {
      expect(
        [for (var d = 1; d <= 7; d++) GroupCopy.weekday(d)],
        ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
      );
    });

    test('group and profile lines', () {
      expect(GroupCopy.groupLine(16), '16 players · you organize');
      expect(GroupCopy.groupLine(1), '1 player · you organize');
      expect(GroupCopy.meLine('+919876543210'), 'Organizer · +91 98765 43210');
      expect(GroupCopy.meLine('+447700900123'), 'Organizer · +447700900123');
      expect(GroupCopy.meLine(null), 'Organizer');
      expect(GroupCopy.lateDropout, '12 h before kickoff');
    });

    test('initials and name rules', () {
      expect(initials('Sunday Ballers'), 'SB');
      expect(initials('achappam'), 'A');
      expect(initials('  the 5 a side crew '), 'T5');
      expect(groupNameError('  '), 'Enter a group name');
      expect(groupNameError('x' * 61), 'Keep it under 60 characters');
      expect(groupNameError(' Sunday Ballers '), isNull);
    });
  });

  group('GroupCubit', () {
    test('loads the group settings', () async {
      final cubit = GroupCubit(repoWith());
      await cubit.load();
      expect(cubit.state.status, GroupStatus.ready);
      expect(cubit.state.settings, settings());
    });

    test('a failed first load shows the retry state', () async {
      final repo = repoWith()..settingsError = Exception('offline');
      final cubit = GroupCubit(repo);
      await cubit.load();
      expect(cubit.state.status, GroupStatus.failed);

      repo.settingsError = null;
      await cubit.load();
      expect(cubit.state.status, GroupStatus.ready);
    });

    test('a failed refresh keeps the page and reports it', () async {
      final repo = repoWith();
      final cubit = GroupCubit(repo);
      await cubit.load();
      repo.settingsError = Exception('offline');
      await cubit.refresh();
      expect(cubit.state.status, GroupStatus.ready);
      expect(cubit.state.failureCount, 1);
      expect(cubit.state.failure!.network, isTrue);
    });

    test(
      'rename trims and saves; unchanged or invalid names are skipped',
      () async {
        final repo = repoWith();
        final cubit = GroupCubit(repo);
        await cubit.load();
        await cubit.rename('  Achappam ');
        expect(cubit.state.settings!.name, 'Achappam');
        expect(repo.renames, ['Achappam']);

        await cubit.rename('Achappam');
        await cubit.rename('   ');
        expect(repo.renames, ['Achappam']);
      },
    );

    test('a failed rename puts the old name back', () async {
      final repo = repoWith()..saveFailure = const GroupFailure(network: true);
      final cubit = GroupCubit(repo);
      await cubit.load();
      await cubit.rename('Achappam');
      expect(cubit.state.settings!.name, 'Sunday Ballers');
      expect(cubit.state.failureCount, 1);
    });

    test('saving defaults; a failure rolls back', () async {
      final repo = repoWith();
      final cubit = GroupCubit(repo);
      await cubit.load();
      const changed = GroupDefaults(turf: 'Turf 360', playersPerSide: 6);
      await cubit.saveDefaults(changed);
      expect(cubit.state.settings!.defaults, changed);
      expect(repo.savedDefaults, [changed]);

      repo.saveFailure = const GroupFailure();
      await cubit.saveDefaults(machaxi);
      expect(cubit.state.settings!.defaults, changed);
      expect(cubit.state.failure!.network, isFalse);
    });
  });

  test('the Players tab picks up a rename', () async {
    final groups = repoWith();
    final players = PlayersCubit(
      groups: groups,
      players: FakePlayersRepository([gp('Arjun')]),
    );
    await players.load();
    expect(players.state.group!.name, 'Sunday Ballers');

    final cubit = GroupCubit(groups);
    await cubit.load();
    await cubit.rename('Achappam');
    await Future<void>.delayed(Duration.zero);
    expect(players.state.group!.name, 'Achappam');
    await players.close();
  });

  group('GroupPage', () {
    late FakeGroupRepository repo;
    late FakeLinkLauncher launcher;

    Future<void> pump(WidgetTester tester, {GroupSettings? s}) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      repo = repoWith(s);
      final auth = FakeAuthRepository();
      launcher = FakeLinkLauncher();
      await tester.pumpWidget(
        RepositoryProvider<LinkLauncher>.value(
          value: launcher,
          child: MaterialApp(
            theme: AppTheme.light(),
            home: BlocProvider(
              create: (_) => SessionCubit(
                auth: auth,
                organizer: FakeOrganizerRepository(hasGroupResult: true),
              ),
              child: BlocProvider(
                create: (_) => GroupCubit(repo)..load(),
                child: const GroupPage(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows the group, defaults, rules and you, like the mockup', (
      tester,
    ) async {
      await pump(tester);
      expect(find.text('Group'), findsOneWidget);
      expect(find.text('SB'), findsOneWidget);
      expect(find.text('Sunday Ballers'), findsOneWidget);
      expect(find.text('16 players · you organize'), findsOneWidget);
      expect(find.text('GAME DEFAULTS'), findsOneWidget);
      expect(find.text('Pre-fill every new game'), findsOneWidget);
      expect(find.text('Machaxi'), findsOneWidget);
      expect(find.text('Sun · 7:00 AM'), findsOneWidget);
      expect(find.text('7v7 · 14 slots'), findsOneWidget);
      expect(find.text('₹2,800'), findsOneWidget);
      expect(find.text('GROUP RULES'), findsOneWidget);
      expect(find.text('12 h before kickoff'), findsOneWidget);
      expect(
        find.text('Dropouts pay unless their slot is filled'),
        findsOneWidget,
      );
      expect(find.text('Karthik'), findsOneWidget);
      expect(find.text('Organizer · +91 98765 43210'), findsOneWidget);
      expect(find.text('Sign out'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('About: Terms and Privacy Policy open in the browser', (
      tester,
    ) async {
      await pump(tester);
      await tester.scrollUntilVisible(find.text('Privacy Policy'), 200);
      expect(find.text('ABOUT'), findsOneWidget);
      await tester.tap(find.text('Terms'));
      await tester.tap(find.text('Privacy Policy'));
      await tester.pumpAndSettle();
      expect(launcher.urls, [Env.termsUrl, Env.privacyUrl]);
      expect(find.bySemanticsLabel('Privacy Policy'), findsOneWidget);
    });

    testWidgets('unset defaults say Not set', (tester) async {
      await pump(tester, s: settings(defaults: const GroupDefaults()));
      expect(find.text('Not set'), findsNWidgets(4));
    });

    testWidgets('touch targets and labels', (tester) async {
      await pump(tester);
      final handle = tester.ensureSemantics();
      expect(find.byTooltip('Edit group name'), findsOneWidget);
      expect(
        tester.getSize(find.byTooltip('Edit group name')).height,
        greaterThanOrEqualTo(44),
      );
      expect(find.bySemanticsLabel('Usual turf, Machaxi'), findsOneWidget);
      expect(
        tester.getSize(find.bySemanticsLabel('Usual turf, Machaxi')).height,
        greaterThanOrEqualTo(44),
      );
      expect(
        tester.getSize(find.widgetWithText(OutlinedButton, 'Sign out')).height,
        greaterThanOrEqualTo(44),
      );
      handle.dispose();
    });

    testWidgets('rename the group', (tester) async {
      await pump(tester);
      await tester.tap(find.byTooltip('Edit group name'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '  ');
      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(find.text('Enter a group name'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Achappam');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(repo.renames, ['Achappam']);
      expect(find.text('Achappam'), findsOneWidget);
      expect(find.text('AC'), findsNothing);
      expect(find.text('A'), findsOneWidget);
    });

    testWidgets('edit the turf; clear it', (tester) async {
      await pump(tester);
      await tester.tap(find.text('Usual turf'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Turf 360');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(repo.savedDefaults.last.turf, 'Turf 360');
      expect(repo.savedDefaults.last.costRupees, 2800);
      expect(find.text('Turf 360'), findsOneWidget);

      await tester.tap(find.text('Usual turf'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle();
      expect(repo.savedDefaults.last.turf, isNull);
      expect(find.text('Not set'), findsOneWidget);
    });

    testWidgets('pick a format', (tester) async {
      await pump(tester);
      await tester.tap(find.text('Format'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('5 a side, 10 slots'));
      await tester.pumpAndSettle();
      expect(repo.savedDefaults.last.playersPerSide, 5);
      expect(find.text('5v5 · 10 slots'), findsOneWidget);
    });

    testWidgets('cost: validated, saved in rupees', (tester) async {
      await pump(tester, s: settings(defaults: const GroupDefaults()));
      await tester.tap(find.text('Booking cost'));
      await tester.pumpAndSettle();
      expect(find.text('Clear'), findsNothing); // nothing to clear
      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(find.text('Enter the cost'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '3200');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(repo.savedDefaults.last.costRupees, 3200);
      expect(find.text('₹3,200'), findsOneWidget);
    });

    testWidgets('kickoff: change the day', (tester) async {
      await pump(tester);
      await tester.tap(find.text('Kickoff'));
      await tester.pumpAndSettle();
      expect(find.text('7:00 AM'), findsOneWidget); // current time
      await tester.tap(find.text('Sat'));
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(repo.savedDefaults.last.weekday, DateTime.saturday);
      expect(repo.savedDefaults.last.kickoff, const Kickoff(7, 0));
      expect(find.text('Sat · 7:00 AM'), findsOneWidget);
    });

    testWidgets('a failed save shows a message and the old value', (
      tester,
    ) async {
      await pump(tester);
      repo.saveFailure = const GroupFailure(network: true);
      await tester.tap(find.text('Format'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('9 a side, 18 slots'));
      await tester.pumpAndSettle();
      expect(
        find.text("Couldn't save. Check your connection."),
        findsOneWidget,
      );
      expect(find.text('7v7 · 14 slots'), findsOneWidget);
    });

    testWidgets('load failure offers Try again', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final failing = repoWith()..settingsError = Exception('offline');
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: BlocProvider(
            create: (_) => GroupCubit(failing)..load(),
            child: const GroupPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text("Couldn't load your group. Check your connection."),
        findsOneWidget,
      );
      failing.settingsError = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Sunday Ballers'), findsOneWidget);
    });
  });
}
