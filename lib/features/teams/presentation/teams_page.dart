import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/router/routes.dart';
import '../../../app/theme/app_theme.dart';
import 'lineup_page.dart';
import 'teams_copy.dart';
import 'teams_cubit.dart';
import 'widgets/balance_card.dart';
import 'widgets/lineup_card.dart';
import 'widgets/team_column.dart';

/// Balanced teams (Teams.dc.html). Organizer only.
class TeamsPage extends StatelessWidget {
  const TeamsPage({super.key, required this.gameId});

  final String gameId;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return BlocBuilder<TeamsCubit, TeamsState>(
      builder: (context, state) {
        final n = state.data?.players.length;
        return Scaffold(
          appBar: AppBar(
            backgroundColor: c.surface,
            titleSpacing: 0,
            toolbarHeight: 64,
            leadingWidth: AppSpacing.screen + AppSizes.minTouch + 4,
            leading: Padding(
              padding: const EdgeInsets.only(left: 12),
              child: IconButton(
                tooltip: 'Back to game',
                icon: const Icon(LucideIcons.arrowLeft, size: 22),
                onPressed: () => context.canPop()
                    ? context.pop()
                    : context.go(Routes.game(gameId)),
              ),
            ),
            shape: Border(bottom: BorderSide(color: c.border)),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Balanced teams',
                  style: AppTypography.number(20).copyWith(color: c.ink),
                ),
                if (n != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    '$n players · ratings visible only to you',
                    style: text.bodySmall!.copyWith(fontSize: 13),
                  ),
                ],
              ],
            ),
          ),
          body: switch (state.status) {
            TeamsStatus.loading => const Center(
              child: CircularProgressIndicator(semanticsLabel: 'Making teams'),
            ),
            TeamsStatus.notFound => const _Message(
              "This game doesn't exist anymore.",
            ),
            TeamsStatus.failed => _Message(
              "Couldn't load the players. Check your connection.",
              action: OutlinedButton(
                onPressed: context.read<TeamsCubit>().load,
                child: const Text('Try again'),
              ),
            ),
            TeamsStatus.tooFew => _Message(
              'Teams need at least $kMinPlayersForTeams players. '
              '${n ?? 0} ${n == 1 ? 'is' : 'are'} in so far.',
            ),
            TeamsStatus.ready => const _Teams(),
          },
          bottomNavigationBar: state.status == TeamsStatus.ready
              ? const _Actions()
              : null,
        );
      },
    );
  }
}

class _Teams extends StatelessWidget {
  const _Teams();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<TeamsCubit>();
    final state = context.watch<TeamsCubit>().state;
    final split = state.split!;
    final text = Theme.of(context).textTheme;
    String nameOf(String id) => state.player(id)?.name ?? '?';

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.blockGapLg,
        AppSpacing.screen,
        AppSpacing.blockGapLg,
      ),
      children: [
        if (state.changes.isNotEmpty) ...[
          _ChangesNotice(
            changes: state.changes,
            onRebalance: cubit.rebalance,
            onDismiss: cubit.dismissChanges,
          ),
          const SizedBox(height: AppSpacing.blockGap),
        ],
        BalanceCard(
          split: split,
          unrated: state.unrated,
          onRate: () => context.go(Routes.players),
        ),
        const SizedBox(height: AppSpacing.blockGap),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TeamColumn(
                blue: true,
                players: split.teamA,
                nameOf: nameOf,
                selected: state.selected,
                onTap: cubit.tap,
              ),
            ),
            const SizedBox(width: AppSpacing.inCard),
            Expanded(
              child: TeamColumn(
                blue: false,
                players: split.teamB,
                nameOf: nameOf,
                selected: state.selected,
                onTap: cubit.tap,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.blockGap),
        Semantics(
          liveRegion: true,
          child: Text(
            state.selected == null
                ? 'Tap two players to swap them by hand'
                : 'Now tap a player in the other team',
            style: text.bodySmall,
            textAlign: TextAlign.center,
          ),
        ),
        _SaveStatus(save: state.save, onRetry: cubit.retrySave),
      ],
    );
  }
}

class _SaveStatus extends StatelessWidget {
  const _SaveStatus({required this.save, required this.onRetry});

  final SaveStatus save;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme.bodySmall!;
    return switch (save) {
      SaveStatus.saved => const SizedBox(height: AppSizes.minTouch),
      SaveStatus.saving => SizedBox(
        height: AppSizes.minTouch,
        child: Center(child: Text('Saving…', style: text)),
      ),
      SaveStatus.failed => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text("Couldn't save.", style: text.copyWith(color: c.danger)),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    };
  }
}

/// "Arjun took Rahul's place" etc., with Rebalance.
class _ChangesNotice extends StatelessWidget {
  const _ChangesNotice({
    required this.changes,
    required this.onRebalance,
    required this.onDismiss,
  });

  final List<String> changes;
  final VoidCallback onRebalance;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 4, 4),
        decoration: BoxDecoration(
          color: c.warningBg,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: c.warningBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      'Players changed since the teams were made',
                      style: text.titleSmall!.copyWith(color: c.warningText),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Dismiss',
                  onPressed: onDismiss,
                  icon: Icon(LucideIcons.x, size: 18, color: c.warningText),
                ),
              ],
            ),
            for (final line in changes)
              Padding(
                padding: const EdgeInsets.only(right: 10, top: 2),
                child: Text(
                  '• $line',
                  style: text.bodyMedium!.copyWith(color: c.warningText),
                ),
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: onRebalance,
                style: TextButton.styleFrom(foregroundColor: c.warning),
                child: const Text('Rebalance'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final cubit = context.read<TeamsCubit>();
    final state = context.watch<TeamsCubit>().state;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.button),
    );
    const size = Size.fromHeight(50);

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screen,
            12,
            AppSpacing.screen,
            16,
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: state.balancing ? null : cubit.reshuffle,
                  style: OutlinedButton.styleFrom(
                    minimumSize: size,
                    shape: shape,
                  ),
                  icon: state.balancing
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(LucideIcons.shuffle, size: 18),
                  label: const Text('Reshuffle'),
                ),
              ),
              const SizedBox(width: AppSpacing.inCard),
              Expanded(
                child: FilledButton.icon(
                  onPressed: state.balancing
                      ? null
                      : () => _openLineup(context, state),
                  style: FilledButton.styleFrom(
                    minimumSize: size,
                    shape: shape,
                    textStyle: Theme.of(context).textTheme.labelLarge,
                  ),
                  icon: const Icon(LucideIcons.share2, size: 18),
                  label: const Text('Share lineup'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openLineup(BuildContext context, TeamsState state) {
    final data = state.data!;
    final split = state.split!;
    LineupEntry entry(String id) {
      final p = state.player(id);
      return (p?.name ?? '?', p?.position);
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LineupPage(
          data: LineupData(
            kickoff: data.dateTime,
            turf: data.turf,
            blue: TeamsCopy.byPosition([
              for (final p in split.teamA) entry(p.id),
            ], (e) => e.$2),
            white: TeamsCopy.byPosition([
              for (final p in split.teamB) entry(p.id),
            ], (e) => e.$2),
            backups: data.backups,
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text, {this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: AppSpacing.screenAuthPadding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    ),
  );
}
