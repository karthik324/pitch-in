import 'teams_data.dart';

/// Brings saved teams up to date with who's playing now (PLAN.md §4.5):
///  * a backup who took a dropped player's slot takes their spot,
///  * anyone else new joins the smaller team (Blue on a tie),
///  * anyone no longer playing is removed.
/// [changes] describes what moved, for the notice on the Teams screen.
({SavedTeams teams, List<String> changes}) reconcileTeams(
  SavedTeams saved,
  TeamsData data,
) {
  final playing = {for (final p in data.players) p.playerId};
  final placed = <String>{};
  // Already listed somewhere: stays where the organizer put them.
  final listed = {
    ...saved.blue,
    ...saved.white,
  }.where(playing.contains).toSet();
  final changes = <String>[];
  String name(String id) => data.names[id] ?? 'A player';

  List<String> keep(List<String> team) {
    final out = <String>[];
    for (final id in team) {
      if (playing.contains(id) && placed.add(id)) {
        out.add(id);
        continue;
      }
      if (playing.contains(id)) continue; // listed twice
      final sub = data.replacements[id];
      if (sub != null &&
          playing.contains(sub) &&
          !listed.contains(sub) &&
          placed.add(sub)) {
        out.add(sub);
        changes.add("${name(sub)} took ${name(id)}'s place");
      } else {
        changes.add('${name(id)} dropped out');
      }
    }
    return out;
  }

  final blue = keep(saved.blue);
  final white = keep(saved.white);

  for (final p in data.players) {
    if (placed.contains(p.playerId)) continue;
    final toBlue = blue.length <= white.length;
    (toBlue ? blue : white).add(p.playerId);
    changes.add('${p.name} added to ${toBlue ? 'Blue' : 'White'}');
  }

  return (teams: SavedTeams(blue: blue, white: white), changes: changes);
}
