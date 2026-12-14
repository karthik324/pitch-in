import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/router/routes.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/formatting/formatters.dart';
import 'details/game_details_cubit.dart';
import 'details/widgets/payments_tab.dart';
import 'details/widgets/players_tab.dart';
import 'details/widgets/result_sheet.dart';
import 'details/widgets/sheets.dart';

/// Game details: players, backups, payments. Design:
/// docs/design/screens/Game.dc.html
class GameDetailsPage extends StatelessWidget {
  const GameDetailsPage({super.key, required this.gameId});

  final String gameId;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;

    return BlocBuilder<GameDetailsCubit, GameDetailsState>(
      builder: (context, state) {
        final cubit = context.read<GameDetailsCubit>();
        final game = state.game;
        final details = state.details;

        return Scaffold(
          appBar: AppBar(
            backgroundColor: c.surface,
            titleSpacing: 0,
            toolbarHeight: 64,
            leadingWidth: AppSpacing.screen + AppSizes.minTouch + 4,
            leading: Padding(
              padding: const EdgeInsets.only(left: 12),
              child: IconButton(
                tooltip: 'Back to games',
                icon: const Icon(LucideIcons.arrowLeft, size: 22),
                onPressed: () =>
                    context.canPop() ? context.pop() : context.go(Routes.games),
              ),
            ),
            shape: Border(bottom: BorderSide(color: c.border)),
            title: game == null
                ? null
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        formatKickoff(game.dateTime, now: cubit.now),
                        style: AppTypography.number(20).copyWith(color: c.ink),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${game.turf} · ${formatRupees(game.totalCost)} · '
                        '${formatRupees(game.sharePerPerson)} each',
                        style: text.bodySmall!.copyWith(fontSize: 13),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
          ),
          body: switch (state.status) {
            GameDetailsStatus.loading => const Center(
              child: CircularProgressIndicator(semanticsLabel: 'Loading game'),
            ),
            GameDetailsStatus.notFound => const _Message(
              "This game doesn't exist anymore.",
            ),
            GameDetailsStatus.failed => _Message(
              "Couldn't load this game. Check your connection.",
              onRetry: cubit.load,
            ),
            GameDetailsStatus.loaded => Column(
              children: [
                _Tabs(
                  selected: state.tab,
                  onSelect: cubit.selectTab,
                  onTeams: () => context.push(Routes.teams(gameId)),
                ),
                if (game!.result != null)
                  _ResultStrip(
                    blue: game.result!.scoreA,
                    white: game.result!.scoreB,
                  ),
                Expanded(
                  child: state.tab == GameDetailsTab.players
                      ? PlayersTab(details: details!, busy: state.busy)
                      : PaymentsTab(details: details!, busy: state.busy),
                ),
                _Footer(
                  everyonePaid:
                      details.stillToPay.isEmpty &&
                      details.summary.owingCount > 0,
                  nobodyYet: details.summary.owingCount == 0,
                  onReminder: () async {
                    final ok = await cubit.copyReminder();
                    if (context.mounted && ok) {
                      showSnack(
                        context,
                        'Reminder copied, paste it in your group',
                      );
                    }
                  },
                  onTeams: () => context.push(Routes.teams(gameId)),
                  // After kickoff the main action is the score.
                  result: cubit.canEnterResult
                      ? (
                          label: game.result == null
                              ? 'Enter result'
                              : 'Edit result',
                          onTap: () async {
                            final done = await showResultSheet(context);
                            if (context.mounted && done != null) {
                              showSnack(context, done);
                            }
                          },
                        )
                      : null,
                ),
              ],
            ),
          },
        );
      },
    );
  }
}

/// Players | Payments | Teams (Teams opens the teams screen).
class _Tabs extends StatelessWidget {
  const _Tabs({
    required this.selected,
    required this.onSelect,
    required this.onTeams,
  });

  final GameDetailsTab selected;
  final ValueChanged<GameDetailsTab> onSelect;
  final VoidCallback onTeams;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget tab(String label, bool on, VoidCallback onTap) => Expanded(
      child: Semantics(
        selected: on,
        button: true,
        child: Material(
          color: on ? c.brand : c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.input),
            side: on ? BorderSide.none : BorderSide(color: c.border),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.input),
            onTap: onTap,
            child: SizedBox(
              height: AppSizes.minTouch,
              child: Center(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.titleSmall!.copyWith(
                    color: on ? c.onBrand : c.ink,
                    fontWeight: on ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    return Container(
      color: c.surface,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        10,
        AppSpacing.screen,
        12,
      ),
      child: Row(
        children: [
          tab(
            'Players',
            selected == GameDetailsTab.players,
            () => onSelect(GameDetailsTab.players),
          ),
          const SizedBox(width: 6),
          tab(
            'Payments',
            selected == GameDetailsTab.payments,
            () => onSelect(GameDetailsTab.payments),
          ),
          const SizedBox(width: 6),
          tab('Teams', false, onTeams),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.everyonePaid,
    required this.nobodyYet,
    required this.onReminder,
    required this.onTeams,
    this.result,
  });

  final bool everyonePaid;
  final bool nobodyYet;
  final VoidCallback onReminder;
  final VoidCallback onTeams;

  /// Replaces Make teams once the game has kicked off.
  final ({String label, VoidCallback onTap})? result;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.button),
    );
    const size = Size.fromHeight(50);
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border)),
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screen,
        12,
        AppSpacing.screen,
        28 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: everyonePaid || nobodyYet ? null : onReminder,
              icon: Icon(
                everyonePaid ? LucideIcons.circleCheck : LucideIcons.copy,
                size: 18,
              ),
              label: Text(everyonePaid ? 'All paid' : 'Copy reminder'),
              style: OutlinedButton.styleFrom(
                minimumSize: size,
                shape: shape,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton(
              onPressed: result?.onTap ?? onTeams,
              style: FilledButton.styleFrom(
                minimumSize: size,
                shape: shape,
                textStyle: Theme.of(context).textTheme.labelLarge,
              ),
              child: Text(result?.label ?? 'Make teams'),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Blue 3 – 2 White" under the tabs once a result is in.
class _ResultStrip extends StatelessWidget {
  const _ResultStrip({required this.blue, required this.white});

  final int blue;
  final int white;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final winner = blue == white
        ? 'Draw'
        : blue > white
        ? 'Blue won'
        : 'White won';
    return Semantics(
      container: true,
      label: 'Result: Blue $blue, White $white. $winner',
      excludeSemantics: true,
      child: Container(
        width: double.infinity,
        color: c.tint,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screen,
          vertical: 10,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Blue', style: text.titleSmall),
            const SizedBox(width: 10),
            Text(
              '$blue – $white',
              style: AppTypography.number(20).copyWith(color: c.ink),
            ),
            const SizedBox(width: 10),
            Text('White', style: text.titleSmall),
            const SizedBox(width: 12),
            Text(winner, style: text.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.message, {this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: AppSpacing.screenPadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(LucideIcons.refreshCw, size: 18),
                label: const Text('Try again'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
