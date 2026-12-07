import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../domain/game.dart';
import '../../../domain/game_details.dart';
import '../game_details_cubit.dart';
import 'dashed_card.dart';
import 'dropout_notice.dart';
import 'participant_row.dart';
import 'sheets.dart';

/// Players tab: confirmed with payment status, backups, dropouts.
class PlayersTab extends StatelessWidget {
  const PlayersTab({super.key, required this.details, required this.busy});

  final GameDetails details;
  final Set<String> busy;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final cubit = context.read<GameDetailsCubit>();
    final game = details.game;
    final confirmed = details.confirmed;
    final backups = details.backups;

    Widget? paymentTrailing(Participation p) => switch (p.paymentStatus) {
      PaymentStatus.confirmed => const StatusChip.paid(),
      PaymentStatus.claimed => PillButton(
        label: 'Confirm paid',
        busy: busy.contains(p.id),
        onPressed: () async {
          final ok = await cubit.markPaid(p);
          if (!ok && context.mounted) {
            showSnack(context, "Couldn't update. Check your connection.");
          }
        },
      ),
      PaymentStatus.unpaid => const StatusChip.unpaid(),
      PaymentStatus.notOwed => null,
    };

    return RefreshIndicator(
      onRefresh: cubit.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen,
          14,
          AppSpacing.screen,
          20,
        ),
        children: [
          SectionHeader(
            title: 'Confirmed · ${confirmed.length}/${game.slots}',
            trailing: '${details.summary.paidCount} paid',
          ),
          const SizedBox(height: 12),
          if (confirmed.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'No one has joined yet. Share the join link from the '
                  'Games tab.',
                  style: text.bodyMedium!.copyWith(color: c.inkMuted),
                ),
              ),
            )
          else
            Card(
              child: Column(
                children: [
                  for (var i = 0; i < confirmed.length; i++)
                    ParticipantRow(
                      name: confirmed[i].name ?? 'Player',
                      subtitle: details.subtitle(confirmed[i]),
                      trailing: paymentTrailing(confirmed[i]),
                      divider: i < confirmed.length - 1,
                      onTap: () =>
                          showPlayerActions(context, confirmed[i], details),
                    ),
                ],
              ),
            ),
          if (backups.isNotEmpty) ...[
            const SizedBox(height: 14),
            const SectionHeader(title: 'Backups'),
            const SizedBox(height: 12),
            DashedCard(
              child: Column(
                children: [
                  for (var i = 0; i < backups.length; i++)
                    ParticipantRow(
                      name: backups[i].name ?? 'Player',
                      subtitle: [
                        details.subtitle(backups[i]),
                        if (i == 0) 'next in line',
                      ].where((s) => s.isNotEmpty).join(' · '),
                      backupNumber: i + 1,
                      firstInLine: i == 0,
                      divider: i < backups.length - 1,
                      onTap: () =>
                          showPlayerActions(context, backups[i], details),
                      trailing: details.canSwap
                          ? SmallOutlinedButton(
                              label: 'Swap in',
                              busy: busy.contains(backups[i].id),
                              onPressed: () async {
                                final swap = await cubit.swapIn(backups[i]);
                                if (!context.mounted) return;
                                if (swap == null) {
                                  showSnack(
                                    context,
                                    "Couldn't swap in. Check your connection.",
                                  );
                                } else {
                                  await showSwapSheet(context, swap);
                                }
                              },
                            )
                          : null,
                    ),
                ],
              ),
            ),
          ],
          for (final d in details.dropouts) ...[
            const SizedBox(height: 12),
            DropoutNotice(
              participation: d,
              hoursBeforeKickoff: details.hoursBeforeKickoff(d),
              share: game.sharePerPerson,
              onTap: () => showPlayerActions(context, d, details),
            ),
          ],
        ],
      ),
    );
  }
}

/// Section label row: "CONFIRMED · 12/14" … "8 paid".
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title.toUpperCase(),
              style: AppTypography.sectionLabel.copyWith(color: c.inkMuted),
            ),
          ),
        ),
        if (trailing != null)
          Text(
            trailing!,
            style: Theme.of(
              context,
            ).textTheme.bodySmall!.copyWith(fontSize: 13),
          ),
      ],
    );
  }
}
