import 'package:flutter/material.dart';
import 'package:team_balancer/team_balancer.dart';

import '../../../../app/theme/app_theme.dart';
import '../teams_copy.dart';

/// "Skill balance": the two totals, a split bar, and the positions line.
/// Organizer only (shows rating totals).
class BalanceCard extends StatelessWidget {
  const BalanceCard({
    super.key,
    required this.split,
    required this.unrated,
    this.onRate,
  });

  final TeamSplit split;
  final int unrated;

  /// Opens the Players tab to rate the unrated players.
  final VoidCallback? onRate;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final (label, warn) = TeamsCopy.balanceLabel(split);
    final total = split.skillA + split.skillB;
    final blueShare = total == 0 ? 0.5 : split.skillA / total;
    final notes = [
      TeamsCopy.positions(split),
      if (split.teamA.length != split.teamB.length) 'Blue has one extra player',
    ];
    final unratedNote = TeamsCopy.unrated(unrated);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text('Skill balance', style: text.titleSmall)),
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
                  label,
                  style: text.labelSmall!.copyWith(
                    color: warn ? c.warning : c.brand,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.inCard),
          Semantics(
            label:
                'Blue ${TeamsCopy.skill(split.skillA)}, '
                'White ${TeamsCopy.skill(split.skillB)}',
            excludeSemantics: true,
            child: Row(
              children: [
                SizedBox(
                  width: 40,
                  child: Text(
                    TeamsCopy.skill(split.skillA),
                    style: AppTypography.number(18).copyWith(color: c.brand),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: SizedBox(
                      height: 10,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            flex: (blueShare * 1000).round(),
                            child: ColoredBox(color: c.brand),
                          ),
                          Container(width: 2, color: c.surface),
                          Expanded(
                            flex: ((1 - blueShare) * 1000).round(),
                            child: ColoredBox(color: c.inputBorder),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 40,
                  child: Text(
                    TeamsCopy.skill(split.skillB),
                    textAlign: TextAlign.right,
                    style: AppTypography.number(18).copyWith(color: c.inkMuted),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.inCard),
          for (final n in notes) Text(n, style: text.bodySmall),
          if (unratedNote != null)
            Row(
              children: [
                Expanded(child: Text(unratedNote, style: text.bodySmall)),
                if (onRate != null)
                  TextButton(
                    onPressed: onRate,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: const Text('Rate players'),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
