import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../domain/group_player.dart';

/// A row of the players list (Players.dc.html): initial, name,
/// "MID · 18 games", rating bar and number ("Rate" when unrated).
class PlayerRow extends StatelessWidget {
  const PlayerRow({
    super.key,
    required this.player,
    required this.onTap,
    this.divider = true,
  });

  final GroupPlayer player;
  final VoidCallback onTap;
  final bool divider;

  static String subtitle(GroupPlayer p) => [
    ?p.position?.code,
    '${p.gamesPlayed} ${p.gamesPlayed == 1 ? 'game' : 'games'}',
    if (p.isOrganizer) 'you',
  ].join(' · ');

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final name = player.name.trim();
    final rating = player.rating;

    return Semantics(
      button: true,
      label:
          '${player.name}, ${subtitle(player)}, '
          '${rating == null ? 'not rated' : 'skill $rating out of $kMaxRating'}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSizes.listRow),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            border: divider
                ? Border(bottom: BorderSide(color: c.divider))
                : null,
          ),
          child: Row(
            children: [
              Container(
                width: AppSizes.avatar,
                height: AppSizes.avatar,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: c.tint,
                ),
                child: Text(
                  name.isEmpty ? '?' : name.characters.first.toUpperCase(),
                  style: text.labelMedium!.copyWith(
                    fontWeight: FontWeight.w700,
                    color: c.brand,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      player.name,
                      style: text.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 1),
                    Text(subtitle(player), style: text.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (rating == null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: c.warningBg,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    'Rate',
                    style: text.labelSmall!.copyWith(color: c.warning),
                  ),
                )
              else ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: SizedBox(
                    width: 56,
                    height: 6,
                    child: LinearProgressIndicator(
                      value: rating / kMaxRating,
                      backgroundColor: c.tint,
                      color: c.brand,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 22,
                  child: Text(
                    '$rating',
                    textAlign: TextAlign.right,
                    style: AppTypography.number(15).copyWith(color: c.brand),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
