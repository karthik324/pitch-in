import 'package:equatable/equatable.dart';

import '../../games/domain/game.dart';

/// Ratings are whole numbers 1–10 (the database allows halves; the app
/// only sets whole numbers).
const kMinRating = 1;
const kMaxRating = 10;

/// A player in the organizer's group. Phone and rating are organizer-only
/// (RLS on `players` and `player_ratings`).
class GroupPlayer extends Equatable {
  const GroupPlayer({
    required this.id,
    required this.name,
    this.phone,
    this.position,
    this.rating,
    this.gamesPlayed = 0,
    this.playedGameIds = const {},
    this.isOrganizer = false,
    this.hasHistory = false,
    this.removed = false,
  });

  final String id;
  final String name;
  final String? phone;

  /// Preferred position (the default on the next join).
  final Position? position;

  /// Private skill rating, 1–10. Null until the organizer rates them.
  final int? rating;

  /// Past games they were confirmed in and didn't drop out of.
  final int gamesPlayed;

  /// Ids of those games (for streaks). Empty for players built without
  /// their history.
  final Set<String> playedGameIds;
  final bool isOrganizer;

  /// Has been in any game (joined, backup, dropped out). Such players can
  /// only be hidden, never deleted, so their history stays.
  final bool hasHistory;

  /// Hidden by the organizer (players.removed_at). Kept for ratings.
  final bool removed;

  GroupPlayer copyWith({
    int? Function()? rating,
    Position? position,
    String? name,
    String? Function()? phone,
    bool? removed,
  }) => GroupPlayer(
    id: id,
    name: name ?? this.name,
    phone: phone != null ? phone() : this.phone,
    position: position ?? this.position,
    rating: rating != null ? rating() : this.rating,
    gamesPlayed: gamesPlayed,
    playedGameIds: playedGameIds,
    isOrganizer: isOrganizer,
    hasHistory: hasHistory,
    removed: removed ?? this.removed,
  );

  @override
  List<Object?> get props => [
    id,
    name,
    phone,
    position,
    rating,
    gamesPlayed,
    playedGameIds,
    isOrganizer,
    hasHistory,
    removed,
  ];
}

/// Unrated first (so it's clear who still needs a rating), then highest
/// rating first; names alphabetically within each.
List<GroupPlayer> sortPlayers(Iterable<GroupPlayer> players) =>
    players.toList()..sort((a, b) {
      final ar = a.rating;
      final br = b.rating;
      if ((ar == null) != (br == null)) return ar == null ? -1 : 1;
      if (ar != null && br != null && ar != br) return br.compareTo(ar);
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
