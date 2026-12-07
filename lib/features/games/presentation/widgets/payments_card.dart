import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/formatting/formatters.dart';
import '../../domain/game_summary.dart';
import 'next_game_card.dart';

/// "Payments" card for the next game; opens game details.
class PaymentsCard extends StatelessWidget {
  const PaymentsCard({super.key, required this.summary, required this.onTap});

  final GameSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final unpaid = summary.unpaidCount;
    final nobodyYet = summary.owingCount == 0;

    final status = nobodyYet
        ? null
        : unpaid == 0
        ? Text('All paid', style: text.labelMedium!.copyWith(color: c.brand))
        : Text(
            '$unpaid unpaid',
            style: text.labelMedium!.copyWith(color: c.warning),
          );
    final caption = nobodyYet
        ? 'Shows who has paid once players join'
        : '${formatRupees(summary.collected)} of '
              '${formatRupees(summary.expected)} collected';

    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: c.tint,
                  borderRadius: BorderRadius.circular(AppRadius.input),
                ),
                child: Icon(LucideIcons.creditCard, size: 22, color: c.brand),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text('Payments', style: text.titleMedium),
                        ),
                        ?status,
                      ],
                    ),
                    const SizedBox(height: 6),
                    HomeProgressBar(
                      fraction: summary.collectedFraction,
                      height: 6,
                      track: c.tint,
                      fill: c.brand,
                    ),
                    const SizedBox(height: 6),
                    Text(caption, style: text.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
