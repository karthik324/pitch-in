import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/setup_page.dart';
import '../../features/auth/presentation/sign_in_page.dart';
import '../../features/games/presentation/create_game_page.dart';
import '../../features/games/presentation/game_details_page.dart';
import '../../features/games/presentation/games_home_page.dart';
import '../../features/group/presentation/group_page.dart';
import '../../features/join/presentation/join_page.dart';
import '../../features/players/presentation/players_page.dart';
import '../../features/teams/presentation/teams_page.dart';
import 'app_shell.dart';
import 'routes.dart';

final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// Builds the app router.
///
/// TODO(auth milestone): add a `redirect` driven by the Supabase auth state
/// (signed out → sign-in, no group yet → setup). `/join/*` must stay public.
GoRouter createRouter({String initialLocation = Routes.signIn}) {
  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: initialLocation,
    routes: [
      GoRoute(path: '/', redirect: (_, _) => Routes.signIn),
      GoRoute(path: Routes.signIn, builder: (_, _) => const SignInPage()),
      GoRoute(path: Routes.setup, builder: (_, _) => const SetupPage()),

      // Player web join page. Public, no login.
      GoRoute(
        path: '/join/:gameId',
        builder: (_, state) =>
            JoinPage(gameId: state.pathParameters['gameId']!),
      ),

      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.games,
                builder: (_, _) => const GamesHomePage(),
                routes: [
                  // Full-screen pages pushed over the shell (no bottom nav).
                  // `new` must come before `:gameId`.
                  GoRoute(
                    path: 'new',
                    parentNavigatorKey: _rootKey,
                    builder: (_, _) => const CreateGamePage(),
                  ),
                  GoRoute(
                    path: ':gameId',
                    parentNavigatorKey: _rootKey,
                    builder: (_, state) => GameDetailsPage(
                      gameId: state.pathParameters['gameId']!,
                    ),
                    routes: [
                      GoRoute(
                        path: 'teams',
                        parentNavigatorKey: _rootKey,
                        builder: (_, state) =>
                            TeamsPage(gameId: state.pathParameters['gameId']!),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.players,
                builder: (_, _) => const PlayersPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: Routes.group, builder: (_, _) => const GroupPage()),
            ],
          ),
        ],
      ),
    ],
  );
}
