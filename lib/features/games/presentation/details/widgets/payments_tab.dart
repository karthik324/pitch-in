import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../../../core/formatting/formatters.dart';
import '../../../domain/game.dart';
import '../../../domain/game_details.dart';
import '../../widgets/next_game_card.dart' show HomeProgressBar;
import '../game_details_cubit.dart';
import 'participant_row.dart';
import 'players_tab.dart' show SectionHeader;
import 'sheets.dart';

/// Payments tab (no mockup; built from the design tokens): summary,
/// waiting to confirm, unpaid, paid (PLAN.md §4.4).
class PaymentsTab extends StatelessWidget {
  const PaymentsTab({super.key, required this.details, required this.busy});

  final GameDetails details;
  final Set<String> busy;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final cubit = context.read<GameDetailsCubit>();
    final s = details.summary;

    Future<void> pay(Participation p) async {
      final ok = await cubit.markPaid(p);
      if (!ok && context.mounted) {
        showSnack(context, "Couldn't update. Check your connection.");
      }
    }

    Widget section(
      String title,
      List<Participation> people,
      Widget? Function(Participation) trailing,
    ) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 14),
        SectionHeader(title: title, trailing: '${people.length}'),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              for (var i = 0; i < people.length; i++)
                ParticipantRow(
                  name: people[i].name ?? 'Player',
                  subtitle: _subtitle(people[i]),
                  trailing: trailing(people[i]),
                  divider: i < people.length - 1,
                  onTap: () => showPlayerActions(context, people[i], details),
                ),
            ],
          ),
        ),
      ],
    );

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
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        formatRupees(s.collected),
                        style: AppTypography.number(
                          28,
                        ).copyWith(color: c.brand),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'of ${formatRupees(s.expected)} collected',
                          style: text.bodyMedium!.copyWith(color: c.inkMuted),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  HomeProgressBar(
                    fraction: s.collectedFraction,
                    height: 6,
                    track: c.tint,
                    fill: c.brand,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.owingCount == 0
                        ? 'Shows who has paid once players join.'
                        : '${s.paidCount} paid · ${s.unpaidCount} to go · '
                              '${formatRupees(details.game.sharePerPerson)} '
                              'each',
                    style: text.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          if (details.waitingToConfirm.isNotEmpty)
            section(
              'Waiting to confirm',
              details.waitingToConfirm,
              (p) => PillButton(
                label: 'Confirm',
                busy: busy.contains(p.id),
                onPressed: () => pay(p),
              ),
            ),
          if (details.unpaid.isNotEmpty)
            section(
              'Unpaid',
              details.unpaid,
              (p) => SmallOutlinedButton(
                label: 'Mark paid',
                busy: busy.contains(p.id),
                onPressed: () => pay(p),
              ),
            ),
          if (details.paid.isNotEmpty)
            section('Paid', details.paid, (_) => const StatusChip.paid()),
        ],
      ),
    );
  }

  String _subtitle(Participation p) {
    final base = details.subtitle(p);
    if (p.state == ParticipationState.dropped) {
      return [base, 'dropped out'].where((s) => s.isNotEmpty).join(' · ');
    }
    if (p.paymentStatus == PaymentStatus.claimed) {
      return [base, 'says paid'].where((s) => s.isNotEmpty).join(' · ');
    }
    return base;
  }
}
