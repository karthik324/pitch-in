import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/formatting/formatters.dart';
import '../../domain/game_summary.dart';

/// The blue hero card for the next game (Main.dc.html, "Next game").
class NextGameCard extends StatelessWidget {
  const NextGameCard({
    super.key,
    required this.summary,
    required this.now,
    required this.onShareLink,
    required this.onMakeTeams,
  });

  final GameSummary summary;
  final DateTime now;
  final VoidCallback onShareLink;
  final VoidCallback onMakeTeams;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final game = summary.game;
    final backups = summary.backups;

    return Semantics(
      container: true,
      label: 'Next game',
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: c.brand,
          borderRadius: BorderRadius.circular(AppRadius.hero),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'NEXT GAME',
                        style: text.labelSmall!.copyWith(
                          color: c.onBrandMuted,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatKickoff(game.dateTime, now: now),
                        style: AppTypography.number(
                          24,
                        ).copyWith(color: c.onBrand),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${game.turf} · ${game.playersPerSide}-a-side',
                        style: text.bodyMedium!.copyWith(color: c.onBrandMuted),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    '${formatRupees(game.sharePerPerson)} each',
                    style: text.labelSmall!.copyWith(
                      color: c.brand,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${summary.filledSlots} of ${game.slots} slots filled',
                    style: text.bodySmall!.copyWith(
                      color: c.onBrand,
                      fontSize: 13,
                    ),
                  ),
                ),
                if (backups > 0)
                  Text(
                    backups == 1 ? '1 backup' : '$backups backups',
                    style: text.bodySmall!.copyWith(
                      color: c.onBrandMuted,
                      fontSize: 13,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            HomeProgressBar(
              fraction: summary.filledFraction,
              height: 8,
              track: c.onBrand.withValues(alpha: 0.25),
              fill: c.onBrand,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _HeroButton(
                    icon: LucideIcons.share2,
                    label: 'Share link',
                    filled: true,
                    onPressed: onShareLink,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _HeroButton(
                    icon: LucideIcons.users,
                    label: 'Make teams',
                    filled: false,
                    onPressed: onMakeTeams,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroButton extends StatelessWidget {
  const _HeroButton({
    required this.icon,
    required this.label,
    required this.filled,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final bool filled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = Theme.of(context).textTheme.labelLarge;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.button),
    );
    final child = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 18),
        const SizedBox(width: 8),
        Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
      ],
    );
    const size = Size.fromHeight(48);
    return filled
        ? FilledButton(
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: c.surface,
              foregroundColor: c.brand,
              minimumSize: size,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              shape: shape,
              textStyle: style,
            ),
            child: child,
          )
        : OutlinedButton(
            onPressed: onPressed,
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.transparent,
              foregroundColor: c.onBrand,
              minimumSize: size,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              shape: shape,
              side: BorderSide(
                color: c.onBrand.withValues(alpha: 0.6),
                width: AppSizes.borderThick,
              ),
              textStyle: style,
            ),
            child: child,
          );
  }
}

/// Rounded progress bar used on the home cards.
class HomeProgressBar extends StatelessWidget {
  const HomeProgressBar({
    super.key,
    required this.fraction,
    required this.height,
    required this.track,
    required this.fill,
  });

  final double fraction;
  final double height;
  final Color track;
  final Color fill;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(height / 2);
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: radius,
        child: Container(
          height: height,
          color: track,
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: fraction.clamp(0, 1),
            child: Container(
              decoration: BoxDecoration(color: fill, borderRadius: radius),
            ),
          ),
        ),
      ),
    );
  }
}
