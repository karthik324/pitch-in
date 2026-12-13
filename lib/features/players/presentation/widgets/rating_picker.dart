import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../domain/group_player.dart';

/// Whole-number rating 1–10, as two rows of five buttons. Tapping the
/// current value again does nothing; clearing is a separate action.
class RatingPicker extends StatelessWidget {
  const RatingPicker({super.key, required this.value, required this.onChanged});

  final int? value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget row(int from) => Row(
      children: [
        for (var n = from; n < from + 5; n++) ...[
          if (n != from) const SizedBox(width: 8),
          Expanded(
            child: _Number(
              n: n,
              selected: n == value,
              onTap: () => onChanged(n),
            ),
          ),
        ],
      ],
    );
    return Semantics(
      container: true,
      label: 'Skill rating',
      child: Column(
        children: [row(kMinRating), const SizedBox(height: 8), row(6)],
      ),
    );
  }
}

class _Number extends StatelessWidget {
  const _Number({required this.n, required this.selected, required this.onTap});

  final int n;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: '$n out of $kMaxRating',
      excludeSemantics: true,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(AppSizes.minTouch),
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
          textStyle: AppTypography.number(16),
        ),
        child: Text('$n'),
      ),
    );
  }
}
