import 'package:flutter/material.dart';
import 'package:team_balancer/team_balancer.dart';

import '../../app/theme/app_theme.dart';

/// GK / DEF / MID / FWD in a row of four.
class PositionPicker extends StatelessWidget {
  const PositionPicker({
    super.key,
    required this.selected,
    required this.onPicked,
    this.error,
    this.label = 'Your position',
  });

  final Position? selected;
  final ValueChanged<Position> onPicked;
  final String? error;

  /// "Your position" on the join page; "Position" for someone else.
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text(label, style: text.labelMedium)),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final p in Position.values) ...[
              if (p != Position.values.first) const SizedBox(width: 8),
              Expanded(
                child: _PositionButton(
                  position: p,
                  selected: p == selected,
                  onTap: () => onPicked(p),
                ),
              ),
            ],
          ],
        ),
        if (error != null) ...[
          const SizedBox(height: 6),
          Semantics(
            liveRegion: true,
            child: Text(
              error!,
              style: text.bodySmall!.copyWith(color: c.danger),
            ),
          ),
        ],
      ],
    );
  }
}

class _PositionButton extends StatelessWidget {
  const _PositionButton({
    required this.position,
    required this.selected,
    required this.onTap,
  });

  final Position position;
  final bool selected;
  final VoidCallback onTap;

  static const _names = {
    Position.gk: 'Goalkeeper',
    Position.def: 'Defender',
    Position.mid: 'Midfielder',
    Position.fwd: 'Forward',
  };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme.titleSmall!;
    return Semantics(
      label: _names[position],
      selected: selected,
      button: true,
      excludeSemantics: true,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(46),
          padding: EdgeInsets.zero,
          backgroundColor: selected ? c.brand : c.surface,
          foregroundColor: selected ? c.onBrand : c.ink,
          side: BorderSide(
            color: selected ? c.brand : c.inputBorder,
            width: AppSizes.borderThick,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.input),
          ),
          textStyle: text.copyWith(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
        child: Text(position.code),
      ),
    );
  }
}
