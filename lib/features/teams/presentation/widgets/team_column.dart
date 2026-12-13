import 'package:flutter/material.dart';
import 'package:team_balancer/team_balancer.dart';

import '../../../../app/theme/app_theme.dart';
import '../teams_copy.dart';

/// "Team Blue" (brand panel) or "Team White" (white panel), one row per
/// player. Rows are tappable for the manual swap.
class TeamColumn extends StatelessWidget {
  const TeamColumn({
    super.key,
    required this.blue,
    required this.players,
    required this.nameOf,
    required this.selected,
    required this.onTap,
  });

  final bool blue;
  final List<BalancePlayer> players;
  final String Function(String id) nameOf;
  final String? selected;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final team = blue ? 'Team Blue' : 'Team White';
    final players = TeamsCopy.byPosition(this.players, (p) => p.position);

    return Semantics(
      container: true,
      label: team,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: blue ? c.brand : c.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: blue
              ? null
              : Border.all(color: c.inputBorder, width: AppSizes.borderThick),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 2, 4, 6),
              child: Semantics(
                header: true,
                child: Text(
                  team,
                  style: AppTypography.number(
                    16,
                  ).copyWith(color: blue ? c.onBrand : c.ink),
                ),
              ),
            ),
            for (final p in players) ...[
              _Row(
                blue: blue,
                name: nameOf(p.id),
                position: p.position?.code,
                selected: p.id == selected,
                onTap: () => onTap(p.id),
              ),
              if (p != players.last) const SizedBox(height: 6),
            ],
            if (players.isEmpty)
              Padding(
                padding: const EdgeInsets.all(4),
                child: Text(
                  'No players',
                  style: text.bodySmall!.copyWith(
                    color: blue ? c.onBrandMuted : c.inkMuted,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.blue,
    required this.name,
    required this.position,
    required this.selected,
    required this.onTap,
  });

  final bool blue;
  final String name;
  final String? position;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final fill = switch ((blue, selected)) {
      (true, false) => c.onBrand.withValues(alpha: 0.14),
      (true, true) => c.onBrand.withValues(alpha: 0.3),
      (false, false) => c.background,
      (false, true) => c.tint,
    };
    final ring = selected ? (blue ? c.onBrand : c.brand) : Colors.transparent;

    return Semantics(
      button: true,
      selected: selected,
      label: [name, ?position].join(', '),
      hint: selected
          ? 'Selected. Tap a player in the other team to swap'
          : null,
      excludeSemantics: true,
      child: Material(
        color: fill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: ring, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.minTouch),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.labelMedium!.copyWith(
                        color: blue ? c.onBrand : c.ink,
                      ),
                    ),
                  ),
                  if (position != null) ...[
                    const SizedBox(width: 6),
                    Text(
                      position!,
                      style: text.labelSmall!.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: blue ? c.onBrandMuted : c.inkMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
