import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/router/routes.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/sharing/share_service.dart';
import '../domain/game.dart';
import '../domain/game_summary.dart';
import 'home/home_cubit.dart';
import 'widgets/games_list.dart';
import 'widgets/next_game_card.dart';
import 'widgets/no_game_card.dart';
import 'widgets/payments_card.dart';

/// Games tab. Design: docs/design/screens/Main.dc.html
/// (Alerts and the notifications bell come with the backups milestone.)
class GamesHomePage extends StatelessWidget {
  const GamesHomePage({super.key});

  Future<void> _share(BuildContext context, Game game) async {
    final text = context.read<HomeCubit>().announcementFor(game);
    if (text == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text("The join link isn't set up yet (JOIN_BASE_URL)."),
          ),
        );
      return;
    }
    await context.read<ShareService>().shareText(text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<HomeCubit, HomeState>(
          builder: (context, state) {
            final cubit = context.read<HomeCubit>();
            return RefreshIndicator(
              onRefresh: cubit.refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  8,
                  AppSpacing.screen,
                  24,
                ),
                children: [
                  _Header(name: state.group?.organizerName),
                  const SizedBox(height: 12),
                  ..._body(context, state),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  List<Widget> _body(BuildContext context, HomeState state) {
    final cubit = context.read<HomeCubit>();
    switch (state.status) {
      case HomeStatus.loading when state.group == null:
        return const [
          SizedBox(
            height: 240,
            child: Center(
              child: CircularProgressIndicator(semanticsLabel: 'Loading games'),
            ),
          ),
        ];
      case HomeStatus.failed:
        return [_LoadError(onRetry: cubit.load)];
      case HomeStatus.loading:
      case HomeStatus.loaded:
        break;
    }

    final now = state.now ?? DateTime.now();
    final overview = state.overview;
    final next = overview.next;
    void open(Game g) => context.push(Routes.game(g.id));

    return [
      if (next == null)
        NoGameCard(onCreate: () => context.push(Routes.createGame))
      else ...[
        NextGameCard(
          summary: GameSummary(next),
          now: now,
          onShareLink: () => _share(context, next),
          onMakeTeams: () => context.push(Routes.teams(next.id)),
        ),
        const SizedBox(height: AppSpacing.blockGap),
        PaymentsCard(summary: GameSummary(next), onTap: () => open(next)),
      ],
      if (overview.later.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.blockGap),
        GamesList(
          title: 'Coming up',
          games: overview.later,
          upcoming: true,
          now: now,
          onTap: open,
        ),
      ],
      if (overview.past.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.blockGap),
        GamesList(
          title: 'Past games',
          games: overview.past,
          now: now,
          onTap: open,
        ),
      ],
    ];
  }
}

String greetingFor(DateTime now) => switch (now.hour) {
  < 12 => 'Good morning',
  < 17 => 'Good afternoon',
  _ => 'Good evening',
};

class _Header extends StatelessWidget {
  const _Header({required this.name});

  final String? name;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final first = name?.trim().split(RegExp(r'\s+')).first;
    final greeting = greetingFor(DateTime.now());

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                first == null || first.isEmpty ? greeting : '$greeting, $first',
                style: text.bodySmall!.copyWith(fontSize: 13),
              ),
              const SizedBox(height: 2),
              Semantics(
                header: true,
                child: Text(
                  'Pitch In',
                  style: text.headlineMedium!.copyWith(color: c.brand),
                ),
              ),
            ],
          ),
        ),
        FilledButton.icon(
          onPressed: () => context.push(Routes.createGame),
          icon: const Icon(LucideIcons.plus, size: 16),
          label: const Text('New game'),
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, AppSizes.minTouch),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            shape: const StadiumBorder(),
            textStyle: text.titleSmall,
          ).copyWith(iconSize: const WidgetStatePropertyAll(16)),
        ),
      ],
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(
              "Couldn't load your games. Check your connection.",
              textAlign: TextAlign.center,
              style: text.bodyMedium,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(LucideIcons.refreshCw, size: 18),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
