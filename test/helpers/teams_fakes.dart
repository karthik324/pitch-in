import 'dart:async';

import 'package:pitch_in/features/games/domain/game.dart';
import 'package:pitch_in/features/teams/domain/teams_data.dart';
import 'package:pitch_in/features/teams/domain/teams_repository.dart';

RosterPlayer rp(String id, {Position? pos, double? skill, String? name}) =>
    RosterPlayer(playerId: id, name: name ?? id, position: pos, skill: skill);

TeamsData teamsData(
  List<RosterPlayer> players, {
  SavedTeams? saved,
  Map<String, String> replacements = const {},
  Map<String, String> extraNames = const {},
  List<String> backups = const [],
  String gameId = 'g1',
}) => TeamsData(
  gameId: gameId,
  turf: 'Machaxi',
  dateTime: DateTime(2026, 12, 12, 20),
  status: GameStatus.full,
  players: players,
  backups: backups,
  names: {for (final p in players) p.playerId: p.name, ...extraNames},
  replacements: replacements,
  saved: saved,
);

class FakeTeamsRepository implements TeamsRepository {
  FakeTeamsRepository([this.data]);

  TeamsData? data;
  Object? fetchError;
  Object? saveError;
  final saves = <SavedTeams>[];
  final _changes = StreamController<void>.broadcast();

  void pushChange() => _changes.add(null);

  @override
  Future<TeamsData?> fetch(String gameId) async {
    final e = fetchError;
    if (e != null) throw e;
    return data;
  }

  @override
  Stream<void> changes(String gameId) => _changes.stream;

  @override
  Future<void> save(String gameId, SavedTeams teams) async {
    final e = saveError;
    if (e != null) throw e;
    saves.add(teams);
  }
}
