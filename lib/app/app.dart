import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/sharing/clipboard_service.dart';
import '../core/sharing/link_launcher.dart';
import '../core/sharing/share_service.dart';
import '../features/auth/domain/auth_repository.dart';
import '../features/auth/domain/organizer_repository.dart';
import '../features/auth/presentation/session/session_cubit.dart';
import '../features/games/domain/game_details_repository.dart';
import '../features/games/domain/games_repository.dart';
import '../features/group/domain/group_repository.dart';
import '../features/players/domain/players_repository.dart';
import '../features/teams/domain/teams_repository.dart';
import 'router/app_router.dart';
import 'router/routes.dart';
import 'theme/app_theme.dart';

class PitchInApp extends StatefulWidget {
  const PitchInApp({
    super.key,
    required this.authRepository,
    required this.organizerRepository,
    required this.groupRepository,
    required this.gamesRepository,
    required this.gameDetailsRepository,
    required this.teamsRepository,
    required this.playersRepository,
    this.shareService = const SystemShareService(),
    this.clipboardService = const SystemClipboardService(),
    this.linkLauncher = const SystemLinkLauncher(),
    this.initialLocation = Routes.splash,
  });

  final AuthRepository authRepository;
  final OrganizerRepository organizerRepository;
  final GroupRepository groupRepository;
  final GamesRepository gamesRepository;
  final GameDetailsRepository gameDetailsRepository;
  final TeamsRepository teamsRepository;
  final PlayersRepository playersRepository;
  final ShareService shareService;
  final ClipboardService clipboardService;
  final LinkLauncher linkLauncher;

  /// Injectable for tests.
  final String initialLocation;

  @override
  State<PitchInApp> createState() => _PitchInAppState();
}

class _PitchInAppState extends State<PitchInApp> {
  late final SessionCubit _session = SessionCubit(
    auth: widget.authRepository,
    organizer: widget.organizerRepository,
  );
  late final GoRouter _router = createRouter(
    session: _session,
    initialLocation: widget.initialLocation,
  );

  @override
  void dispose() {
    _router.dispose();
    _session.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: widget.authRepository),
        RepositoryProvider.value(value: widget.organizerRepository),
        RepositoryProvider<GroupRepository>.value(
          value: widget.groupRepository,
        ),
        RepositoryProvider<GamesRepository>.value(
          value: widget.gamesRepository,
        ),
        RepositoryProvider<ShareService>.value(value: widget.shareService),
        RepositoryProvider<ClipboardService>.value(
          value: widget.clipboardService,
        ),
        RepositoryProvider<GameDetailsRepository>.value(
          value: widget.gameDetailsRepository,
        ),
        RepositoryProvider<LinkLauncher>.value(value: widget.linkLauncher),
        RepositoryProvider<TeamsRepository>.value(
          value: widget.teamsRepository,
        ),
        RepositoryProvider<PlayersRepository>.value(
          value: widget.playersRepository,
        ),
      ],
      child: BlocProvider.value(
        value: _session,
        child: MaterialApp.router(
          title: 'Pitch In',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          themeMode: ThemeMode.light,
          routerConfig: _router,
          // Dark status-bar icons on the app's light screens. Splash and
          // sign-in (blue) set light icons inside this; without a default,
          // their style stayed after leaving them.
          builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.dark,
            child: child!,
          ),
        ),
      ),
    );
  }
}
