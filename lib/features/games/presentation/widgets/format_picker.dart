import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../domain/new_game.dart';

/// 5v5 … 11v11 tiles, four per row (Create.dc.html, "Format").
class FormatPicker extends StatelessWidget {
  const FormatPicker({
    super.key,
    required this.selected,
    required this.onChanged,
    this.enabled = true,
  });

  final int selected;
  final ValueChanged<int> onChanged;
  final bool enabled;

  static const _perRow = 4;
  static const _gap = 8.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = (constraints.maxWidth - _gap * (_perRow - 1)) / _perRow;
        return Wrap(
          spacing: _gap,
          runSpacing: _gap,
          children: [
            for (final n in kFormats)
              SizedBox(
                width: w,
                child: _FormatTile(
                  playersPerSide: n,
                  selected: n == selected,
                  onTap: enabled ? () => onChanged(n) : null,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _FormatTile extends StatelessWidget {
  const _FormatTile({
    required this.playersPerSide,
    required this.selected,
    required this.onTap,
  });

  final int playersPerSide;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(AppRadius.input);
    final n = playersPerSide;

    return Semantics(
      button: true,
      selected: selected,
      label: '$n a side, ${n * 2} slots',
      excludeSemantics: true,
      child: Material(
        color: selected ? c.brand : c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? c.brand : c.inputBorder,
            width: AppSizes.borderThick,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: SizedBox(
            height: 56,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${n}v$n',
                  style: text.titleMedium!.copyWith(
                    fontWeight: FontWeight.w700,
                    color: selected ? c.onBrand : c.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${n * 2} slots',
                  style: text.bodySmall!.copyWith(
                    fontSize: 11,
                    color: selected ? c.onBrandMuted : c.inkMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
