import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_theme.dart';
import '../../core/sharing/link_launcher.dart';
import 'domain/device_identity.dart';
import 'domain/join_repository.dart';
import 'presentation/join_cubit.dart';
import 'presentation/join_page.dart';

/// The player web app (`lib/main_join.dart`): only `/join/<gameId>`.
/// Separate from the organizer app, so players never load sign-in code.
class JoinApp extends StatefulWidget {
  const JoinApp({
    super.key,
    required this.repository,
    required this.identity,
    this.initialLocation,
    this.clock,
    this.linkLauncher = const SystemLinkLauncher(),
  });

  final JoinRepository repository;
  final DeviceIdentity identity;

  /// Injectable for tests; on the web the browser's address is used.
  final String? initialLocation;
  final DateTime Function()? clock;

  /// Opens the Privacy Policy and Terms.
  final LinkLauncher linkLauncher;

  @override
  State<JoinApp> createState() => _JoinAppState();
}

class _JoinAppState extends State<JoinApp> {
  late final GoRouter _router = GoRouter(
    initialLocation: widget.initialLocation,
    routes: [
      GoRoute(
        path: '/join/:gameId',
        builder: (_, state) {
          final id = state.pathParameters['gameId']!;
          return BlocProvider(
            // Keyed so opening another game's link starts fresh.
            key: ValueKey(id),
            create: (_) => JoinCubit(
              gameId: id,
              repository: widget.repository,
              identity: widget.identity,
              clock: widget.clock,
            )..load(),
            child: const JoinPage(),
          );
        },
      ),
    ],
    errorBuilder: (_, _) => const _NoGame(),
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<LinkLauncher>.value(
      value: widget.linkLauncher,
      child: MaterialApp.router(
        title: 'Pitch In',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        themeMode: ThemeMode.light,
        routerConfig: _router,
      ),
    );
  }
}

/// The bare domain, or a mistyped link.
class _NoGame extends StatelessWidget {
  const _NoGame();

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.colors.surface,
    body: const JoinMessage(
      title: 'Open your game link',
      body:
          'Pitch In works from the link your organizer shares in WhatsApp. '
          'Tap it there to join.',
    ),
  );
}
