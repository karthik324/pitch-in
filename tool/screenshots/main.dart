// Store screenshots: the real app on in-memory demo data (made-up names and
// numbers, never real players). Not part of the app build.
//
//   flutter run -t tool/screenshots/main.dart --dart-define=SCREEN=games
//
// SCREEN: games (default), game, teams, players, group. Then capture with
// `adb exec-out screencap -p > docs/store/screenshots/<n>-<screen>.png`.
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pitch_in/app/app.dart';
import 'package:pitch_in/features/games/domain/game.dart';
import 'package:pitch_in/features/group/domain/group_repository.dart';
import 'package:pitch_in/features/group/domain/group_settings.dart';
import 'package:pitch_in/features/games/domain/new_game.dart';
import 'package:pitch_in/features/players/domain/group_player.dart';
import 'package:pitch_in/features/players/domain/player_stats.dart';
import 'package:pitch_in/features/players/domain/results_ratings.dart';

import '../../test/helpers/fakes.dart';
import '../../test/helpers/game_builders.dart';
import '../../test/helpers/players_fakes.dart';
import '../../test/helpers/teams_fakes.dart';

const _screen = String.fromEnvironment('SCREEN', defaultValue: 'games');

typedef _Demo = ({String name, Position pos, int rating});

const List<_Demo> _squad = [
  (name: 'Rohan Mehta', pos: Position.mid, rating: 7),
  (name: 'Arjun Nair', pos: Position.fwd, rating: 8),
  (name: 'Joel Thomas', pos: Position.gk, rating: 7),
  (name: 'Vikram Rao', pos: Position.def, rating: 6),
  (name: 'Sameer Khan', pos: Position.mid, rating: 8),
  (name: 'Nikhil Menon', pos: Position.def, rating: 5),
  (name: 'Aditya Iyer', pos: Position.fwd, rating: 6),
  (name: 'Faizal Ali', pos: Position.gk, rating: 6),
  (name: 'Karan Shah', pos: Position.mid, rating: 7),
  (name: 'Dev Patel', pos: Position.def, rating: 7),
  (name: 'Rahul Varma', pos: Position.fwd, rating: 9),
  (name: 'Siddharth Das', pos: Position.mid, rating: 5),
  (name: 'Manu George', pos: Position.def, rating: 6),
  (name: 'Pranav Pillai', pos: Position.fwd, rating: 7),
  (name: 'Imran Sheikh', pos: Position.mid, rating: 6),
  (name: 'Tony Joseph', pos: Position.def, rating: 5),
];

String _id(int i) => 'demo-$i';
String _phone(int i) =>
    '+9198765${(10000 + i * 137).toString().padLeft(5, '0')}';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  final now = DateTime.now();
  // Next Sunday, 7 AM.
  final daysToSunday = (DateTime.sunday - now.weekday) % 7;
  final next = DateTime(
    now.year,
    now.month,
    now.day + (daysToSunday == 0 ? 7 : daysToSunday),
    7,
  );

  // 12 of 14 in, 2 backups; most have paid.
  final people = [
    for (var i = 0; i < 12; i++)
      part(
        id: _id(i),
        name: _squad[i].name,
        position: _squad[i].pos,
        phone: _phone(i),
        organizer: i == 0,
        pay: i < 8
            ? PaymentStatus.confirmed
            : i == 8
            ? PaymentStatus.claimed
            : PaymentStatus.unpaid,
      ),
    for (var i = 12; i < 14; i++)
      part(
        id: _id(i),
        name: _squad[i].name,
        position: _squad[i].pos,
        phone: _phone(i),
        role: ParticipationRole.backup,
        backupOrder: i - 11,
        pay: PaymentStatus.notOwed,
      ),
  ];
  final nextGame = game(
    id: 'next',
    at: next,
    turf: 'Kickers Arena',
    totalCost: 280000,
    status: GameStatus.open,
    people: people,
  );
  final past = [
    for (var w = 1; w <= 3; w++)
      game(
        id: 'past-$w',
        at: next.subtract(Duration(days: 7 * w)),
        turf: 'Kickers Arena',
        status: GameStatus.played,
        hasTeams: true,
        result: GameResult(scoreA: [5, 3, 4][w - 1], scoreB: [4, 3, 6][w - 1]),
        people: [
          for (var i = 0; i < 14; i++)
            part(
              id: '${_id(i)}-w$w',
              name: _squad[i].name,
              position: _squad[i].pos,
              pay: PaymentStatus.confirmed,
            ),
        ],
      ),
  ];

  final groups =
      FakeGroupRepository(
          group: const CurrentGroup(
            id: 'demo-group',
            name: 'Sunday Ballers',
            organizerName: 'Rohan Mehta',
          ),
        )
        ..settings = GroupSettings(
          id: 'demo-group',
          name: 'Sunday Ballers',
          playerCount: _squad.length,
          defaults: const GroupDefaults(
            turf: 'Kickers Arena',
            weekday: DateTime.sunday,
            kickoff: Kickoff(7, 0),
            playersPerSide: 7,
            costRupees: 2800,
          ),
          myPlayerId: _id(0),
          myName: 'Rohan Mehta',
          myPhone: _phone(0),
        );

  final pastIds = [for (final g in past) g.id];
  final players =
      FakePlayersRepository([
          for (var i = 0; i < _squad.length; i++)
            GroupPlayer(
              id: _id(i),
              name: _squad[i].name,
              phone: _phone(i),
              position: _squad[i].pos,
              // A couple still to rate, as in a real group.
              rating: i == 13 || i == 15 ? null : _squad[i].rating,
              gamesPlayed: i < 14 ? 12 + (i * 5) % 9 : 2,
              playedGameIds: i < 14 ? pastIds.toSet() : const {},
              isOrganizer: i == 0,
              hasHistory: true,
            ),
        ])
        ..pastGames = [
          for (final g in past) PastGame(id: g.id, kickoff: g.dateTime),
        ]
        ..ratedGames = [
          for (final g in past)
            RatedGame(
              kickoff: g.dateTime,
              teamA: [for (var i = 0; i < 14; i += 2) _id(i)],
              teamB: [for (var i = 1; i < 14; i += 2) _id(i)],
              scoreA: g.result!.scoreA,
              scoreB: g.result!.scoreB,
            ),
        ];

  final teams = FakeTeamsRepository(
    teamsData(
      [
        for (var i = 0; i < 12; i++)
          rp(
            _id(i),
            name: _squad[i].name,
            pos: _squad[i].pos,
            skill: _squad[i].rating.toDouble(),
          ),
      ],
      gameId: 'next',
      backups: [_id(12), _id(13)],
    ),
  );

  final location = switch (_screen) {
    'game' => '/games/next',
    'teams' => '/games/next/teams',
    'players' => '/players',
    'group' => '/group',
    _ => '/games',
  };

  runApp(
    PitchInApp(
      authRepository: FakeAuthRepository(initialUserId: 'demo-organizer'),
      organizerRepository: FakeOrganizerRepository(hasGroupResult: true),
      groupRepository: groups,
      gamesRepository: FakeGamesRepository([nextGame, ...past]),
      gameDetailsRepository: FakeGameDetailsRepository(nextGame)..now = now,
      teamsRepository: teams,
      playersRepository: players,
      initialLocation: location,
    ),
  );
}
