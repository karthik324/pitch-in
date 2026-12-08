import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/formatting/formatters.dart';
import '../../../games/domain/game.dart';
import '../../domain/join_page_data.dart';
import '../join_cubit.dart';
import '../join_copy.dart';

/// "You're in · MID" / "You're backup #2" / "You dropped out", with a
/// "Not you?" link for shared phones.
class MyStatusCard extends StatelessWidget {
  const MyStatusCard({super.key, required this.data});

  final JoinPageData data;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final me = data.me!;
    final pos = me.position?.code;

    final (IconData icon, String title, String? note, bool warn) = switch (me) {
      MyEntry(isActive: true, isBackup: false) => (
        LucideIcons.circleCheck,
        "You're in",
        null,
        false,
      ),
      MyEntry(isActive: true, isBackup: true) => (
        LucideIcons.hourglass,
        "You're backup #${me.backupOrder ?? ''}".trim(),
        'If someone drops out, you may get their slot. '
            '${_cap(JoinCopy.organizer(data))} will let you know.',
        false,
      ),
      _ => (
        LucideIcons.circleX,
        'You dropped out',
        JoinCopy.droppedOut(data),
        me.state == ParticipationState.dropped &&
            me.paymentStatus == PaymentStatus.unpaid &&
            !me.isBackup,
      ),
    };

    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
        decoration: BoxDecoration(
          color: warn ? c.warningBg : c.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: warn ? c.warningBorder : c.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: AppSizes.avatar,
                  height: AppSizes.avatar,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: warn ? c.surface : c.tint,
                  ),
                  child: Icon(
                    icon,
                    size: 20,
                    color: warn ? c.warning : c.brand,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: text.titleLarge!.copyWith(fontSize: 18),
                      ),
                      Text(
                        [?pos, me.name].join(' · '),
                        style: text.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => context.read<JoinCubit>().forgetMe(),
                  child: Text(
                    'Not you?',
                    style: text.labelMedium!.copyWith(color: c.brand),
                  ),
                ),
              ],
            ),
            if (note != null)
              Padding(
                padding: const EdgeInsets.only(top: 10, right: 8),
                child: Text(
                  note,
                  style: text.bodyMedium!.copyWith(
                    color: warn ? c.warningText : c.inkMuted,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  static String _cap(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

/// "I've paid ₹200", then "Waiting for Karthik to confirm", then "Paid".
/// Nothing when the player doesn't owe.
class PaymentAction extends StatelessWidget {
  const PaymentAction({super.key, required this.data, required this.busy});

  final JoinPageData data;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final me = data.me!;
    final organizer = JoinCopy.organizer(data);

    switch (me.paymentStatus) {
      case PaymentStatus.notOwed:
        return const SizedBox.shrink();
      case PaymentStatus.unpaid:
        return OutlinedButton(
          onPressed: busy
              ? null
              : () => context.read<JoinCubit>().claimPayment(),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(AppSizes.input),
            side: BorderSide(color: c.inputBorder, width: AppSizes.borderThick),
          ),
          child: busy
              ? const _Spinner()
              : Text("I've paid ${formatRupees(data.game.sharePerPerson)}"),
        );
      case PaymentStatus.claimed:
      case PaymentStatus.confirmed:
        final confirmed = me.paymentStatus == PaymentStatus.confirmed;
        return Semantics(
          liveRegion: true,
          child: Container(
            constraints: const BoxConstraints(minHeight: AppSizes.input),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: c.tint,
              borderRadius: BorderRadius.circular(AppRadius.button),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  confirmed ? LucideIcons.check : LucideIcons.clock,
                  size: 18,
                  color: c.brand,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    confirmed
                        ? 'Paid ${formatRupees(data.game.sharePerPerson)}'
                        : 'Paid · waiting for $organizer to confirm',
                    style: text.labelLarge!.copyWith(color: c.brandHover),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        );
    }
  }
}

class _Spinner extends StatelessWidget {
  const _Spinner({this.onBrand = false});

  final bool onBrand;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 20,
    child: CircularProgressIndicator(
      strokeWidth: 2.5,
      color: onBrand ? context.colors.onBrand : context.colors.brand,
    ),
  );
}

/// Big primary button ("I'm in", "Join as backup", "Join again").
class JoinButton extends StatelessWidget {
  const JoinButton({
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
    return FilledButton(
      onPressed: busy ? () {} : onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(AppSizes.buttonLg),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.buttonLg),
        ),
        textStyle: Theme.of(context).textTheme.labelLarge!.copyWith(
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
      ),
      child: busy
          ? Semantics(label: label, child: const _Spinner(onBrand: true))
          : Text(label),
    );
  }
}

/// "This game has kicked off" etc. Shown instead of the form once the game
/// is closed.
class InfoNote extends StatelessWidget {
  const InfoNote({super.key, required this.text, this.icon = LucideIcons.info});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.tint,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: c.brand),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium!.copyWith(color: c.brandHover),
            ),
          ),
        ],
      ),
    );
  }
}
