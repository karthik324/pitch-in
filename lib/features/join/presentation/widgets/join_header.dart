import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/formatting/formatters.dart';
import '../../domain/join_page_data.dart';

/// Blue header: who invited you, kickoff, turf (Join.dc.html).
class JoinHeader extends StatelessWidget {
  const JoinHeader({super.key, required this.data, required this.now});

  final JoinPageData data;
  final DateTime now;

  /// How far the summary card overlaps the header.
  static const overlap = 52.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final game = data.game;
    final muted = text.bodyMedium!.copyWith(color: c.onBrandMuted);
    final organizer = data.organizerName;

    return Container(
      color: c.brand,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        40,
        AppSpacing.screen,
        72 - overlap,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pitch In',
            style: text.titleLarge!.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: c.onBrand,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            organizer == null
                ? "You're invited to play"
                : '$organizer invited you to play',
            style: muted,
          ),
          const SizedBox(height: 4),
          Semantics(
            header: true,
            child: Text(
              formatKickoff(game.dateTime, now: now),
              style: text.displaySmall!.copyWith(color: c.onBrand),
            ),
          ),
          const SizedBox(height: 4),
          Text('${game.turf} · ${game.playersPerSide}-a-side', style: muted),
        ],
      ),
    );
  }
}

/// "₹200 your share | 2 slots left | 2 backups", floating over the header's
/// bottom edge.
class JoinSummaryCard extends StatelessWidget {
  const JoinSummaryCard({super.key, required this.data});

  final JoinPageData data;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final backups = data.backups.length;
    final slotsLeft = data.slotsLeft;

    return Stack(
      children: [
        // The header colour continues behind the card's top half.
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: JoinHeader.overlap,
          child: ColoredBox(color: c.brand),
        ),
        Padding(
          padding: AppSpacing.screenPadding,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: c.border),
              boxShadow: c.floatingShadow,
            ),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  _Stat(
                    value: formatRupees(data.game.sharePerPerson),
                    label: 'your share',
                  ),
                  VerticalDivider(width: 1, thickness: 1, color: c.tint),
                  _Stat(
                    value: '$slotsLeft',
                    label: slotsLeft == 1 ? 'slot left' : 'slots left',
                  ),
                  VerticalDivider(width: 1, thickness: 1, color: c.tint),
                  _Stat(
                    value: '$backups',
                    label: backups == 1 ? 'backup' : 'backups',
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Expanded(
      child: MergeSemantics(
        child: Column(
          children: [
            Text(
              value,
              style: AppTypography.number(20).copyWith(color: c.brand),
            ),
            const SizedBox(height: 2),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
