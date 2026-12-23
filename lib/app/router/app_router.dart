import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/domain/auth_repository.dart';
import '../../features/auth/domain/organizer_repository.dart';
import '../../features/auth/presentation/session/session_cubit.dart';
import '../../features/auth/presentation/setup/setup_cubit.dart';
import '../../features/auth/presentation/setup_page.dart';
import '../../features/auth/presentation/sign_in/sign_in_cubit.dart';
import '../../features/auth/presentation/sign_in_page.dart';
import '../../features/auth/presentation/splash_page.dart';
import '../../core/sharing/clipboard_service.dart';
import '../../features/games/presentation/create/create_game_cubit.dart';
import '../../features/games/presentation/create_game_page.dart';
import '../../features/games/domain/game_details_repository.dart';
import '../../features/games/presentation/details/game_details_cubit.dart';
import '../../features/games/presentation/game_details_page.dart';
import '../../features/games/domain/games_repository.dart';
import '../../features/games/presentation/games_home_page.dart';
import '../../features/games/presentation/home/home_cubit.dart';
import '../../features/group/domain/group_repository.dart';
import '../../features/group/presentation/group_cubit.dart';
import '../../features/group/presentation/group_page.dart';
import '../../features/players/domain/players_repository.dart';
import '../../features/players/presentation/players_cubit.dart';
import '../../features/players/presentation/players_page.dart';
import '../../features/teams/domain/teams_repository.dart';
import '../../features/teams/presentation/teams_cubit.dart';
import '../../features/teams/presentation/teams_page.dart';
import 'app_shell.dart';
import 'auth_redirect.dart';
import 'routes.dart';
import 'stream_listenable.dart';

/// Builds the app router. Organizer routes follow [session] (see
/// [authRedirect]). The player join page is a separate web app
/// (`lib/main_join.dart`).
GoRouter createRouter({
  required SessionCubit session,
  String initialLocation = Routes.splash,
}) {
  final rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');
  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: initialLocation,
    refreshListenable: StreamListenable(session.stream),
    redirect: (_, state) => authRedirect(session.state.status, state.uri),
    routes: [
      GoRoute(path: Routes.splash, builder: (_, _) => const SplashPage()),
      GoRoute(
        path: Routes.signIn,
        builder: (context, _) => BlocProvider(
          create: (_) => SignInCubit(context.read<AuthRepository>()),
          child: const SignInPage(),
        ),
      ),
      GoRoute(
        path: Routes.setup,
        builder: (context, _) => BlocProvider(
          create: (_) => SetupCubit(
            organizer: context.read<OrganizerRepository>(),
            session: session,
            initialName: context.read<AuthRepository>().currentUser?.name,
          ),
          child: const SetupPage(),
        ),
      ),

      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.games,
                // Lives as long as the Games tab (indexed stack), so switching
                // tabs doesn't reload.
                builder: (context, _) => BlocProvider(
                  create: (_) => HomeCubit(
                    groups: context.read<GroupRepository>(),
                    games: context.read<GamesRepository>(),
                    signedIn: () =>
                        session.state.status != SessionStatus.signedOut,
                    playerEdits: context.read<PlayersRepository>().edited,
                  )..load(),
                  child: const GamesHomePage(),
                ),
                routes: [
                  // Full-screen pages pushed over the shell (no bottom nav).
                  // `new` must come before `:gameId`.
                  GoRoute(
                    path: 'new',
                    parentNavigatorKey: rootKey,
                    builder: (context, _) => BlocProvider(
                      create: (_) => CreateGameCubit(
                        groups: context.read<GroupRepository>(),
                        games: context.read<GamesRepository>(),
                        clipboard: context.read<ClipboardService>(),
                      )..load(),
                      child: const CreateGamePage(),
                    ),
                  ),
                  GoRoute(
                    path: ':gameId',
                    parentNavigatorKey: rootKey,
                    builder: (context, state) {
                      final id = state.pathParameters['gameId']!;
                      return BlocProvider(
                        create: (_) => GameDetailsCubit(
                          gameId: id,
                          repository: context.read<GameDetailsRepository>(),
                          clipboard: context.read<ClipboardService>(),
                        )..load(),
                        child: GameDetailsPage(gameId: id),
                      );
                    },
                    routes: [
                      GoRoute(
                        path: 'teams',
                        parentNavigatorKey: rootKey,
                        builder: (context, state) {
                          final id = state.pathParameters['gameId']!;
                          return BlocProvider(
                            create: (_) => TeamsCubit(
                              gameId: id,
                              repository: context.read<TeamsRepository>(),
                            )..load(),
                            child: TeamsPage(gameId: id),
                          );
                        },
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
                builder: (context, _) => BlocProvider(
                  create: (_) => PlayersCubit(
                    groups: context.read<GroupRepository>(),
                    players: context.read<PlayersRepository>(),
                    changes: context.read<GamesRepository>().changes,
                    signedIn: () =>
                        session.state.status != SessionStatus.signedOut,
                  )..load(),
                  child: const PlayersPage(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.group,
                builder: (context, _) => BlocProvider(
                  create: (_) => GroupCubit(
                    context.read<GroupRepository>(),
                    players: context.read<PlayersRepository>(),
                  )..load(),
                  child: const GroupPage(),
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
