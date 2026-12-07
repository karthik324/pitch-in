import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_theme.dart';

/// Empty state in the hero card's style: no upcoming game.
class NoGameCard extends StatelessWidget {
  const NoGameCard({super.key, required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.brand,
        borderRadius: BorderRadius.circular(AppRadius.hero),
      ),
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
            'No game coming up',
            style: AppTypography.number(24).copyWith(color: c.onBrand),
          ),
          const SizedBox(height: 4),
          Text(
            'Create the next game, then share the join link in your '
            'WhatsApp group.',
            style: text.bodyMedium!.copyWith(color: c.onBrandMuted),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(LucideIcons.calendarPlus, size: 18),
              label: const Text('Create a game'),
              style: FilledButton.styleFrom(
                backgroundColor: c.surface,
                foregroundColor: c.brand,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.button),
                ),
                textStyle: text.labelLarge,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
