import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/formatting/formatters.dart';
import '../../domain/game.dart';
import '../../domain/game_summary.dart';

/// A titled card of games (Past games / Coming up), one row each.
class GamesList extends StatelessWidget {
  const GamesList({
    super.key,
    required this.title,
    required this.games,
    required this.onTap,
    required this.now,
    this.upcoming = false,
  });

  final String title;
  final List<Game> games;
  final ValueChanged<Game> onTap;
  final DateTime now;

  /// Upcoming rows show the kickoff and slots instead of score and payments.
  final bool upcoming;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            title.toUpperCase(),
            style: AppTypography.sectionLabel.copyWith(color: c.inkMuted),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          child: Column(
            children: [
              for (var i = 0; i < games.length; i++)
                _GameRow(
                  summary: GameSummary(games[i]),
                  upcoming: upcoming,
                  now: now,
                  divider: i < games.length - 1,
                  onTap: () => onTap(games[i]),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GameRow extends StatelessWidget {
  const _GameRow({
    required this.summary,
    required this.upcoming,
    required this.now,
    required this.divider,
    required this.onTap,
  });

  final GameSummary summary;
  final bool upcoming;
  final DateTime now;
  final bool divider;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final game = summary.game;
    final r = game.result;

    final title = upcoming
        ? formatKickoff(game.dateTime, now: now)
        : formatShortDate(game.dateTime);
    final subtitle = upcoming
        ? '${game.turf} · ${summary.filledSlots}/${game.slots} in'
        : r != null
        ? 'Blue ${r.scoreA} – ${r.scoreB} White'
        : game.turf;

    final (String? chip, bool warn) = upcoming
        ? (null, false)
        : summary.isSettled
        ? ('Settled', false)
        : summary.unpaidCount > 0
        ? ('${summary.unpaidCount} unpaid', true)
        : summary.owingCount > 0
        ? ('Paid', false)
        : (null, false);

    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: AppSizes.listRow),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          border: divider ? Border(bottom: BorderSide(color: c.tint)) : null,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: text.titleSmall),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: text.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (chip != null) ...[
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: warn ? c.warningBg : c.tint,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  chip,
                  style: text.labelSmall!.copyWith(
                    color: warn ? c.warning : c.brand,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
