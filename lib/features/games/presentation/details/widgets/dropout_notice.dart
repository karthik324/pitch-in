import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../../../core/formatting/formatters.dart';
import '../../../domain/game.dart';

/// "Rahul · late dropout (8 h before kickoff) · replaced by Arjun".
class DropoutNotice extends StatelessWidget {
  const DropoutNotice({
    super.key,
    required this.participation,
    required this.hoursBeforeKickoff,
    required this.share,
    this.onTap,
  });

  final Participation participation;
  final int? hoursBeforeKickoff;
  final int share;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = Theme.of(
      context,
    ).textTheme.bodySmall!.copyWith(fontSize: 13, color: c.warningText);
    final p = participation;
    final when = p.lateDropout
        ? 'late dropout${hoursBeforeKickoff == null ? '' : ' ($hoursBeforeKickoff h before kickoff)'}'
        : 'dropped out';
    final outcome = switch (p.state) {
      ParticipationState.replaced =>
        p.replacedByName == null
            ? 'replaced'
            : 'replaced by ${p.replacedByName}',
      _ =>
        p.paymentStatus == PaymentStatus.confirmed
            ? 'slot open, paid'
            : 'slot open, owes ${formatRupees(share)}',
    };

    return Material(
      color: c.warningBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: c.warningBorder),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Icon(LucideIcons.triangleAlert, size: 18, color: c.warning),
              const SizedBox(width: 10),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: p.name ?? 'A player',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      TextSpan(text: ' · $when · $outcome'),
                    ],
                  ),
                  style: style,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
