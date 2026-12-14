import 'package:team_balancer/team_balancer.dart';

/// Wording for the Teams screen, kept pure so it's unit-tested.
abstract final class TeamsCopy {
  /// "Very even" / "Even" / "Uneven", by the gap in total skill.
  static (String label, bool warn) balanceLabel(TeamSplit s) =>
      switch (s.skillGap) {
        <= 1 => ('Very even', false),
        <= 3 => ('Even', false),
        _ => ('Uneven', true),
      };

  /// "Positions matched: 1 GK · 2 DEF · 2 MID · 2 FWD each", or the counts
  /// per side when they differ.
  static String positions(TeamSplit s) {
    final used = [
      for (final p in Position.values)
        if (s.countsA[p]! + s.countsB[p]! > 0) p,
    ];
    if (used.isEmpty) return 'No positions picked';
    if (s.positionsMatched) {
      return 'Positions matched: '
          '${used.map((p) => '${s.countsA[p]} ${p.code}').join(' · ')} each';
    }
    return 'Positions (Blue–White): '
        '${used.map((p) => '${p.code} ${s.countsA[p]}–${s.countsB[p]}').join(' · ')}';
  }

  /// GK, DEF, MID, FWD, then no position; join order kept within each.
  static List<T> byPosition<T>(List<T> players, Position? Function(T) pos) {
    int rank(T p) => pos(p)?.index ?? Position.values.length;
    final indexed = players.indexed.toList()
      ..sort((a, b) {
        final r = rank(a.$2).compareTo(rank(b.$2));
        return r != 0 ? r : a.$1.compareTo(b.$1);
      });
    return [for (final (_, p) in indexed) p];
  }

  static String? unrated(int n) => switch (n) {
    0 => null,
    1 => '1 player unrated, counted as 5',
    _ => '$n players unrated, counted as 5',
  };

  /// Totals like "43.5" / "43".
  static String skill(double v) {
    // Results-based skills have long decimals: show one place at most.
    final r = (v * 10).round() / 10;
    return r == r.roundToDouble() ? r.toStringAsFixed(0) : r.toStringAsFixed(1);
  }
}
