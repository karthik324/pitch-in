import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../../../core/formatting/formatters.dart';
import '../../../../../core/sharing/link_launcher.dart';
import '../../../domain/game.dart';
import '../../../domain/game_details.dart';
import '../../../domain/game_summary.dart';
import '../game_details_cubit.dart';

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Tapping a player: payment actions, WhatsApp, drop out.
Future<void> showPlayerActions(
  BuildContext context,
  Participation p,
  GameDetails details,
) {
  final cubit = context.read<GameDetailsCubit>();
  final launcher = context.read<LinkLauncher>();
  final name = p.name ?? 'Player';
  final owes = GameSummary.owesShare(p);
  final canDrop =
      p.isActive &&
      p.phone != null &&
      details.game.status != GameStatus.settled;

  return showModalBottomSheet<void>(
    context: context,
    builder: (sheet) {
      final c = sheet.colors;
      final text = Theme.of(sheet).textTheme;
      Widget item(
        IconData icon,
        String label,
        Future<void> Function() onTap, {
        bool danger = false,
      }) => ListTile(
        leading: Icon(icon, color: danger ? c.danger : c.ink),
        title: Text(
          label,
          style: text.titleMedium!.copyWith(color: danger ? c.danger : null),
        ),
        onTap: () async {
          Navigator.of(sheet).pop();
          await onTap();
        },
      );

      Future<void> pay(bool paid) async {
        final ok = paid ? await cubit.markPaid(p) : await cubit.markUnpaid(p);
        if (context.mounted) {
          showSnack(
            context,
            ok
                ? (paid ? '$name marked as paid' : '$name marked as unpaid')
                : "Couldn't update. Check your connection.",
          );
        }
      }

      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: text.titleLarge),
                  if (details.subtitle(p).isNotEmpty)
                    Text(details.subtitle(p), style: text.bodySmall),
                ],
              ),
            ),
            if (owes && p.paymentStatus == PaymentStatus.claimed)
              item(LucideIcons.check, 'Confirm paid', () => pay(true)),
            if (owes && p.paymentStatus == PaymentStatus.unpaid)
              item(LucideIcons.banknote, 'Mark paid', () => pay(true)),
            if (owes && p.paymentStatus != PaymentStatus.unpaid)
              item(LucideIcons.undo2, 'Mark unpaid', () => pay(false)),
            if (p.phone != null)
              item(LucideIcons.messageCircle, 'WhatsApp $name', () async {
                final ok = await launcher.openWhatsApp(phone: p.phone!);
                if (!ok && context.mounted) {
                  showSnack(context, "Couldn't open WhatsApp.");
                }
              }),
            if (canDrop)
              item(
                LucideIcons.userMinus,
                'Drop out',
                () => _confirmDropOut(context, p, details),
                danger: true,
              ),
            const SizedBox(height: 8),
          ],
        ),
      );
    },
  );
}

Future<void> _confirmDropOut(
  BuildContext context,
  Participation p,
  GameDetails details,
) async {
  final cubit = context.read<GameDetailsCubit>();
  final name = p.name ?? 'This player';
  final share = formatRupees(details.game.sharePerPerson);
  final isBackup = p.role == ParticipationRole.backup;
  final body = isBackup
      ? '$name leaves the backup list.'
      : details.backups.length == 1
      ? '${details.backups.first.name ?? 'The backup'} will take the slot '
            'automatically, and $name won\'t owe anything.'
      : details.backups.isEmpty
      ? '$name still owes $share unless someone takes the slot.'
      : '$name still owes $share until you swap in a backup.';

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (d) => AlertDialog(
      title: Text('Drop $name out?'),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(d).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(d).pop(true),
          style: TextButton.styleFrom(foregroundColor: d.colors.danger),
          child: const Text('Drop out'),
        ),
      ],
    ),
  );
  if (confirmed != true) return;

  final (ok, swap) = await cubit.dropOut(p);
  if (!context.mounted) return;
  if (!ok) {
    showSnack(context, "Couldn't drop $name out. Check your connection.");
  } else if (swap != null) {
    await showSwapSheet(context, swap);
  } else {
    showSnack(context, '$name dropped out');
  }
}

/// After a swap (PLAN.md §4.3): notify the backup, copy for the group.
Future<void> showSwapSheet(BuildContext context, SwapOutcome swap) {
  final cubit = context.read<GameDetailsCubit>();
  final launcher = context.read<LinkLauncher>();
  final joined = swap.joined.name ?? 'The backup';
  final dropped = swap.dropped.name ?? 'the dropout';
  final share = formatRupees(cubit.state.game?.sharePerPerson ?? 0);
  final phone = swap.joined.phone;

  return showModalBottomSheet<void>(
    context: context,
    builder: (sheet) {
      final text = Theme.of(sheet).textTheme;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('$joined is in', style: text.titleLarge),
              const SizedBox(height: 6),
              Text(
                "$joined takes $dropped's slot and now owes $share. "
                "$dropped doesn't owe anything.",
                style: text.bodyMedium!.copyWith(color: sheet.colors.inkMuted),
              ),
              const SizedBox(height: 18),
              if (phone != null) ...[
                FilledButton.icon(
                  onPressed: () async {
                    Navigator.of(sheet).pop();
                    final ok = await launcher.openWhatsApp(
                      phone: phone,
                      text: cubit.youreInMessage(),
                    );
                    if (!ok && context.mounted) {
                      showSnack(context, "Couldn't open WhatsApp.");
                    }
                  },
                  icon: const Icon(LucideIcons.messageCircle, size: 18),
                  label: Text('Notify $joined'),
                ),
                const SizedBox(height: 10),
              ],
              OutlinedButton.icon(
                onPressed: () async {
                  Navigator.of(sheet).pop();
                  await cubit.copyBackupInMessage(swap);
                  if (context.mounted) {
                    showSnack(context, 'Copied, paste it in your group');
                  }
                },
                icon: const Icon(LucideIcons.copy, size: 18),
                label: const Text('Copy for group'),
              ),
            ],
          ),
        ),
      );
    },
  );
}
