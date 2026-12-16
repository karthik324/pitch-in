import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/legal_links.dart';
import '../../../core/widgets/football_icon.dart';
import '../../games/domain/game.dart';
import '../domain/join_page_data.dart';
import 'join_copy.dart';
import 'join_cubit.dart';
import 'widgets/join_form.dart';
import 'widgets/join_header.dart';
import 'widgets/my_status.dart';
import 'widgets/whos_in.dart';

/// Player join page (Join.dc.html), opened from the WhatsApp link. No login.
class JoinPage extends StatelessWidget {
  const JoinPage({super.key});

  /// Phone-width column, centred on wide screens.
  static const maxWidth = 480.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return BlocListener<JoinCubit, JoinState>(
      listenWhen: (a, b) => a.failureCount != b.failureCount,
      listener: (context, state) {
        final kind = state.failure;
        if (kind == null) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(JoinCopy.failure(kind))));
      },
      child: Scaffold(
        backgroundColor: c.surface,
        body: BlocBuilder<JoinCubit, JoinState>(
          buildWhen: (a, b) => a.status != b.status,
          builder: (context, state) => switch (state.status) {
            JoinStatus.loading => const Center(
              child: CircularProgressIndicator(),
            ),
            JoinStatus.notFound => const JoinMessage(
              title: "This link doesn't work",
              body:
                  'The game may have been deleted. Ask the organizer to '
                  'share the link again.',
            ),
            JoinStatus.loadFailed => JoinMessage(
              title: "Couldn't load the game",
              body: 'Check your connection and try again.',
              action: OutlinedButton(
                onPressed: () => context.read<JoinCubit>().load(),
                child: const Text('Try again'),
              ),
            ),
            JoinStatus.ready => const _Ready(),
          },
        ),
      ),
    );
  }
}

class _Ready extends StatelessWidget {
  const _Ready();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<JoinCubit>();
    final state = context.watch<JoinCubit>().state;
    final data = state.data!;
    final now = cubit.now();

    return SafeArea(
      top: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: JoinPage.maxWidth),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                JoinHeader(data: data, now: now),
                JoinSummaryCard(data: data),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screen,
                    AppSpacing.blockGapLg,
                    AppSpacing.screen,
                    32,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ..._main(context, state, data, now),
                      const SizedBox(height: 28),
                      WhosIn(data: data),
                      const SizedBox(height: 24),
                      const LegalLinks(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _main(
    BuildContext context,
    JoinState state,
    JoinPageData data,
    DateTime now,
  ) {
    final cubit = context.read<JoinCubit>();
    final me = data.me;
    final closed = data.game.isClosed(now);
    final busy = state.busy;
    const gap = SizedBox(height: 10);

    // First visit to this game (or joined from another device under a
    // different number): the form.
    if (me == null) {
      if (closed) return [InfoNote(text: _closedText(data))];
      return [
        const JoinForm(),
        const SizedBox(height: 22),
        JoinButton(
          label: data.joinsAsBackup ? 'Join as backup' : "I'm in",
          busy: busy == JoinAction.join,
          onPressed: cubit.join,
        ),
        if (data.joinsAsBackup) ...[
          gap,
          Text(
            data.slotsLeft == 0
                ? "All slots are taken. You'll be next in line if someone "
                      'drops out.'
                : 'Backups are waiting, so you join the line.',
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
        gap,
        Text(
          "No app needed · you'll be remembered on this device",
          style: Theme.of(context).textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
      ];
    }

    return [
      MyStatusCard(data: data),
      const SizedBox(height: AppSpacing.blockGapLg),
      ..._spaced([
        if (!me.isActive && !closed)
          JoinButton(
            label: data.joinsAsBackup ? 'Join again as backup' : 'Join again',
            busy: busy == JoinAction.join,
            onPressed: cubit.rejoin,
          ),
        if (me.paymentStatus != PaymentStatus.notOwed)
          PaymentAction(data: data, busy: busy == JoinAction.claim),
        if (closed) InfoNote(text: _closedText(data)),
        if (me.isActive && !closed)
          Center(
            child: busy == JoinAction.dropOut
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    ),
                  )
                : TextButton(
                    onPressed: busy != null
                        ? null
                        : () => _confirmDropOut(context, data, now),
                    child: Text(
                      me.isBackup
                          ? 'Leave the backup list'
                          : "Can't make it? Drop out",
                    ),
                  ),
          ),
      ]),
    ];
  }

  /// [children] with a 10 px gap between each.
  List<Widget> _spaced(List<Widget> children) => [
    for (final (i, w) in children.indexed) ...[
      if (i > 0) const SizedBox(height: 10),
      w,
    ],
  ];

  String _closedText(JoinPageData d) =>
      d.game.status == GameStatus.played || d.game.status == GameStatus.settled
      ? 'This game has been played. The list is locked.'
      : 'This game has kicked off. The list is locked.';

  Future<void> _confirmDropOut(
    BuildContext context,
    JoinPageData data,
    DateTime now,
  ) async {
    final c = context.colors;
    final backup = data.me!.isBackup;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: c.surface,
        title: Text(backup ? 'Leave the backups?' : 'Drop out?'),
        content: Text(JoinCopy.dropOutConsequence(data, now)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(backup ? 'Stay' : 'Stay in'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: c.danger),
            child: Text(backup ? 'Leave' : 'Drop out'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await context.read<JoinCubit>().dropOut();
    }
  }
}

/// Full-page message (bad link, load failure).
class JoinMessage extends StatelessWidget {
  const JoinMessage({
    super.key,
    required this.title,
    required this.body,
    this.action,
  });

  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: JoinPage.maxWidth),
        child: Padding(
          padding: AppSpacing.screenAuthPadding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FootballIcon(size: 40, color: c.brand),
              const SizedBox(height: 16),
              Text(
                title,
                style: text.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                body,
                style: text.bodyMedium!.copyWith(color: c.inkMuted),
                textAlign: TextAlign.center,
              ),
              if (action != null) ...[const SizedBox(height: 20), action!],
            ],
          ),
        ),
      ),
    );
  }
}
