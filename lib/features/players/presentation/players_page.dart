import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_theme.dart';
import '../../games/domain/game.dart';
import '../domain/players_repository.dart';
import 'players_cubit.dart';
import 'widgets/player_row.dart';
import 'widgets/player_sheets.dart';

/// Players tab (Players.dc.html). Organizer only.
class PlayersPage extends StatelessWidget {
  const PlayersPage({super.key});

  static String failureText(PlayersFailureKind kind) => switch (kind) {
    PlayersFailureKind.network => "Couldn't save. Check your connection.",
    PlayersFailureKind.duplicatePhone =>
      'Someone in your group already has this number.',
    PlayersFailureKind.unknown => "Couldn't save. Try again.",
  };

  @override
  Widget build(BuildContext context) {
    return BlocListener<PlayersCubit, PlayersState>(
      listenWhen: (a, b) => a.failureCount != b.failureCount,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(failureText(state.failure!))));
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: BlocBuilder<PlayersCubit, PlayersState>(
            builder: (context, state) {
              final cubit = context.read<PlayersCubit>();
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
                    _Header(state: state),
                    const SizedBox(height: 12),
                    ..._body(context, state),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  List<Widget> _body(BuildContext context, PlayersState state) {
    final cubit = context.read<PlayersCubit>();
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    switch (state.status) {
      case PlayersStatus.loading:
        return const [
          SizedBox(
            height: 240,
            child: Center(
              child: CircularProgressIndicator(
                semanticsLabel: 'Loading players',
              ),
            ),
          ),
        ];
      case PlayersStatus.failed:
        return [
          const SizedBox(height: 80),
          Text(
            "Couldn't load your players. Check your connection.",
            textAlign: TextAlign.center,
            style: text.bodyLarge,
          ),
          const SizedBox(height: 16),
          Center(
            child: OutlinedButton(
              onPressed: cubit.load,
              child: const Text('Try again'),
            ),
          ),
        ];
      case PlayersStatus.ready:
        final visible = state.visible;
        final unrated = state.players.where((p) => p.rating == null).length;
        return [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: c.tint,
              borderRadius: BorderRadius.circular(AppRadius.input),
            ),
            child: Row(
              children: [
                Icon(LucideIcons.lock, size: 18, color: c.brand),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Ratings are private. Only you can see them.',
                    style: text.bodySmall!.copyWith(
                      fontSize: 13,
                      color: c.brandHover,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _Filters(selected: state.filter, onPicked: cubit.filterBy),
          const SizedBox(height: 12),
          if (unrated > 0 && state.filter == null) ...[
            Text(
              unrated == 1
                  ? '1 player to rate. Unrated players count as 5 in teams.'
                  : '$unrated players to rate. Unrated players count as 5 '
                        'in teams.',
              style: text.bodySmall,
            ),
            const SizedBox(height: 8),
          ],
          if (visible.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Text(
                state.players.isEmpty
                    ? 'No players yet. They appear here when they join a '
                          'game, or tap Add.'
                    : 'No ${state.filter!.code} players yet.',
                textAlign: TextAlign.center,
                style: text.bodyMedium!.copyWith(color: c.inkMuted),
              ),
            )
          else
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: c.border),
              ),
              child: Column(
                children: [
                  for (final (i, p) in visible.indexed)
                    PlayerRow(
                      player: p,
                      divider: i < visible.length - 1,
                      onTap: () => showPlayerSheet(context, p.id),
                    ),
                ],
              ),
            ),
        ];
    }
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.state});

  final PlayersState state;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final group = state.group;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text('Players', style: text.headlineMedium),
              ),
              if (group != null && state.status == PlayersStatus.ready)
                Text(
                  '${state.players.length} in ${group.name}',
                  style: text.bodySmall!.copyWith(fontSize: 13),
                ),
            ],
          ),
        ),
        if (state.status == PlayersStatus.ready)
          FilledButton.icon(
            onPressed: () => showAddPlayerSheet(context),
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, AppSizes.minTouch),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: const StadiumBorder(),
              textStyle: text.titleSmall,
            ),
            icon: const Icon(LucideIcons.plus, size: 16),
            label: const Text('Add'),
          ),
      ],
    );
  }
}

/// All / GK / DEF / MID / FWD.
class _Filters extends StatelessWidget {
  const _Filters({required this.selected, required this.onPicked});

  final Position? selected;
  final ValueChanged<Position?> onPicked;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    Widget chip(String label, Position? value) {
      final on = value == selected;
      return Expanded(
        child: Semantics(
          button: true,
          selected: on,
          label: value == null ? 'All positions' : label,
          excludeSemantics: true,
          child: OutlinedButton(
            onPressed: () => onPicked(value),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(AppSizes.minTouch),
              padding: EdgeInsets.zero,
              shape: const StadiumBorder(),
              backgroundColor: on ? c.brand : c.surface,
              foregroundColor: on ? c.onBrand : c.ink,
              side: BorderSide(
                color: on ? c.brand : c.inputBorder,
                width: AppSizes.borderThick,
              ),
              textStyle: text.labelMedium,
            ),
            child: Text(label),
          ),
        ),
      );
    }

    return Row(
      children: [
        chip('All', null),
        for (final p in Position.values) ...[
          const SizedBox(width: 6),
          chip(p.code, p),
        ],
      ],
    );
  }
}
