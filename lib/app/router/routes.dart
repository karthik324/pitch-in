/// Route paths. Use these instead of string literals.
abstract final class Routes {
  // Organizer auth
  /// Session restore / group check.
  static const splash = '/';
  static const signIn = '/sign-in';
  static const setup = '/setup';

  // Bottom-nav tabs
  static const games = '/games';
  static const players = '/players';
  static const group = '/group';

  // Games (full screen, no bottom nav)
  static const createGame = '/games/new';
  static String game(String id) => '/games/$id';
  static String teams(String id) => '/games/$id/teams';

  // Player web join link: https://<domain>/join/<gameId>
  static String join(String gameId) => '/join/$gameId';
}
