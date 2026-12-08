import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../games/presentation/details/widgets/participant_row.dart';
import '../../../games/presentation/details/widgets/players_tab.dart'
    show SectionHeader;
import '../../domain/join_page_data.dart';

/// The live list: who's in, then the backups in line. Names and positions
/// only; no phone numbers or payments.
class WhosIn extends StatelessWidget {
  const WhosIn({super.key, required this.data});

  final JoinPageData data;

  @override
  Widget build(BuildContext context) {
    final confirmed = data.confirmed;
    final backups = data.backups;
    final myId = data.me?.isActive == true ? data.me!.participationId : null;

    String subtitle(JoinPlayer p) =>
        [?p.position?.code, if (p.participationId == myId) 'you'].join(' · ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: "Who's in",
          trailing: '${confirmed.length}/${data.game.slots}',
        ),
        const SizedBox(height: AppSpacing.inCard),
        _Card(
          children: confirmed.isEmpty
              ? [const _Empty("Nobody's in yet. Be the first!")]
              : [
                  for (final (i, p) in confirmed.indexed)
                    ParticipantRow(
                      name: p.name,
                      subtitle: subtitle(p),
                      divider: i < confirmed.length - 1,
                    ),
                ],
        ),
        if (backups.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.blockGapLg),
          SectionHeader(title: 'Backups', trailing: '${backups.length}'),
          const SizedBox(height: AppSpacing.inCard),
          _Card(
            children: [
              for (final (i, p) in backups.indexed)
                ParticipantRow(
                  name: p.name,
                  subtitle: subtitle(p),
                  backupNumber: i + 1,
                  firstInLine: i == 0,
                  divider: i < backups.length - 1,
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: c.border),
      ),
      child: Column(children: children),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
  );
}
