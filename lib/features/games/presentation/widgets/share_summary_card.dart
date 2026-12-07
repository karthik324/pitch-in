import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/formatting/formatters.dart';

/// "Each player pays ₹200" (Create.dc.html, Summary).
class ShareSummaryCard extends StatelessWidget {
  const ShareSummaryCard({
    super.key,
    required this.costRupees,
    required this.slots,
    required this.shareRupees,
  });

  final int? costRupees;
  final int slots;
  final int? shareRupees;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final share = shareRupees;
    final cost = costRupees;

    return Semantics(
      container: true,
      liveRegion: true,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Text(
                      'Each player pays',
                      style: text.bodyMedium!.copyWith(color: c.inkMuted),
                    ),
                  ),
                  Text(
                    share == null ? '₹–' : formatRupees(share * 100),
                    style: AppTypography.number(28).copyWith(color: c.brand),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                cost == null || cost == 0
                    ? 'Enter the total cost to see each share. Fixed once '
                          'created: a dropout pays unless someone takes their '
                          'slot.'
                    : '${formatRupees(cost * 100)} ÷ $slots slots'
                          '${cost % slots == 0 ? '' : ', rounded up'}. '
                          'Fixed: a dropout pays unless someone takes their '
                          'slot.',
                style: text.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
