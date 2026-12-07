import 'package:flutter/material.dart';

import '../../../../../app/theme/app_theme.dart';

/// A player row (Game.dc.html): avatar or backup number, name, subtitle,
/// and a trailing chip or button. Tapping opens the player's actions.
class ParticipantRow extends StatelessWidget {
  const ParticipantRow({
    super.key,
    required this.name,
    required this.subtitle,
    this.trailing,
    this.backupNumber,
    this.firstInLine = false,
    this.divider = true,
    this.onTap,
  });

  final String name;
  final String subtitle;
  final Widget? trailing;

  /// Shows a numbered badge instead of the initial (backup list).
  final int? backupNumber;
  final bool firstInLine;
  final bool divider;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final initial = name.trim().isEmpty
        ? '?'
        : name.trim().characters.first.toUpperCase();
    final n = backupNumber;

    final avatar = Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: n == null ? c.tint : null,
        border: n == null
            ? null
            : Border.all(
                color: firstInLine ? c.brand : c.backupBorder,
                width: AppSizes.borderThick,
              ),
      ),
      child: Text(
        n == null ? initial : '$n',
        style: text.labelMedium!.copyWith(
          fontWeight: FontWeight.w700,
          color: n == null || firstInLine ? c.brand : c.inkMuted,
        ),
      ),
    );

    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: AppSizes.listRow),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          border: divider ? Border(bottom: BorderSide(color: c.divider)) : null,
        ),
        child: Row(
          children: [
            ExcludeSemantics(child: avatar),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: text.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 1),
                    Text(subtitle, style: text.bodySmall),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 8), trailing!],
          ],
        ),
      ),
    );
  }
}

/// "Paid" (brand on tint) / "Unpaid" (warning on warningBg) pill.
class StatusChip extends StatelessWidget {
  const StatusChip.paid({super.key}) : label = 'Paid', warn = false;
  const StatusChip.unpaid({super.key}) : label = 'Unpaid', warn = true;
  const StatusChip({super.key, required this.label, this.warn = false});

  final String label;
  final bool warn;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: warn ? c.warningBg : c.tint,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: Theme.of(
          context,
        ).textTheme.labelSmall!.copyWith(color: warn ? c.warning : c.brand),
      ),
    );
  }
}

/// Small pill button (e.g. "Confirm paid"): 32 px visually, 48 px to tap.
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return FilledButton(
      onPressed: busy ? null : onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 32),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        shape: const StadiumBorder(),
        tapTargetSize: MaterialTapTargetSize.padded,
        textStyle: Theme.of(context).textTheme.labelSmall,
      ),
      child: busy
          ? SizedBox.square(
              dimension: 14,
              child: CircularProgressIndicator(strokeWidth: 2, color: c.brand),
            )
          : Text(label),
    );
  }
}

/// Outlined small button (e.g. "Swap in", "Mark paid"): 36 px visually.
class SmallOutlinedButton extends StatelessWidget {
  const SmallOutlinedButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return OutlinedButton(
      onPressed: busy ? null : onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 36),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        tapTargetSize: MaterialTapTargetSize.padded,
        side: BorderSide(color: c.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: Theme.of(context).textTheme.labelMedium,
      ),
      child: busy
          ? SizedBox.square(
              dimension: 14,
              child: CircularProgressIndicator(strokeWidth: 2, color: c.brand),
            )
          : Text(label),
    );
  }
}
