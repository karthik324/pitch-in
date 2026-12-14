import 'game.dart';

/// One game's players, backups and payments (Game.dc.html). Organizer only;
/// RLS limits everything to the organizer's own group.
abstract interface class GameDetailsRepository {
  /// The game with participant details, or null if it doesn't exist (or
  /// isn't the organizer's).
  Future<Game?> fetchGame(String gameId);

  /// Fires when the game or its participations change (players joining,
  /// "I've paid" taps). Listeners re-fetch.
  Stream<void> changes(String gameId);

  /// Confirm a claim, mark paid in cash, or undo.
  Future<void> setPaymentStatus(String participationId, PaymentStatus status);

  /// Moves [backupId] into the slot [droppedId] left (database function
  /// `swap_in_backup`).
  Future<void> swapIn({required String droppedId, required String backupId});

  /// Saves or corrects the score (Blue = team A) and marks the game played.
  Future<void> saveResult(
    String gameId, {
    required int blue,
    required int white,
  });

  /// Removes the score; the game goes back to teams made (or open / full).
  Future<void> removeResult(String gameId);

  /// Drops a player out on their behalf (they told the organizer directly).
  /// Same rules as the join page: late flag, automatic swap with exactly
  /// one backup, the dropout owes unless replaced.
  Future<void> dropOut({required String gameId, required String phone});
}
