import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/config/env.dart';
import '../../../core/widgets/legal_links.dart';

import '../../../app/theme/app_theme.dart';
import '../../auth/presentation/session/session_cubit.dart';
import '../../players/presentation/widgets/edit_player_sheet.dart';
import 'group_copy.dart';
import 'group_cubit.dart';
import 'widgets/delete_account_dialog.dart';
import 'widgets/edit_sheets.dart';
import 'widgets/group_sections.dart';

/// Group tab (Group.dc.html): name, game defaults, rules, you. Organizer
/// only.
class GroupPage extends StatelessWidget {
  const GroupPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<GroupCubit, GroupState>(
      listenWhen: (a, b) => a.failureCount != b.failureCount,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                state.failure!.network
                    ? "Couldn't save. Check your connection."
                    : "Couldn't save. Try again.",
              ),
            ),
          );
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: BlocBuilder<GroupCubit, GroupState>(
            builder: (context, state) => RefreshIndicator(
              onRefresh: context.read<GroupCubit>().refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  8,
                  AppSpacing.screen,
                  24,
                ),
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'Group',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ..._body(context, state),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _body(BuildContext context, GroupState state) {
    final text = Theme.of(context).textTheme;
    switch (state.status) {
      case GroupStatus.loading:
        return const [
          SizedBox(
            height: 240,
            child: Center(
              child: CircularProgressIndicator(semanticsLabel: 'Loading group'),
            ),
          ),
        ];
      case GroupStatus.failed:
        return [
          const SizedBox(height: 80),
          Text(
            "Couldn't load your group. Check your connection.",
            textAlign: TextAlign.center,
            style: text.bodyLarge,
          ),
          const SizedBox(height: 16),
          Center(
            child: OutlinedButton(
              onPressed: context.read<GroupCubit>().load,
              child: const Text('Try again'),
            ),
          ),
        ];
      case GroupStatus.ready:
        final s = state.settings!;
        final d = s.defaults;
        return [
          GroupCard(
            name: s.name,
            subtitle: GroupCopy.groupLine(s.playerCount),
            onEdit: () => showRenameSheet(context),
          ),
          const SizedBox(height: AppSpacing.blockGap),
          const SectionTitle(
            'Game defaults',
            trailing: 'Pre-fill every new game',
          ),
          const SizedBox(height: 6),
          SettingsList(
            children: [
              SettingRow(
                label: 'Usual turf',
                value: GroupCopy.turf(d),
                onTap: () => showTurfSheet(context),
              ),
              SettingRow(
                label: 'Kickoff',
                value: GroupCopy.kickoff(d),
                onTap: () => showKickoffSheet(context),
              ),
              SettingRow(
                label: 'Format',
                value: GroupCopy.format(d),
                onTap: () => showFormatSheet(context),
              ),
              SettingRow(
                label: 'Booking cost',
                value: GroupCopy.cost(d),
                onTap: () => showCostSheet(context),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.blockGap),
          const SectionTitle('Group rules'),
          const SizedBox(height: 6),
          SettingsList(
            children: [
              SettingRow(
                label: 'Late dropout after',
                value: GroupCopy.lateDropout(s.lateDropoutHours),
                onTap: () => showLateDropoutSheet(context),
              ),
              const InfoRow(label: 'Dropouts pay unless their slot is filled'),
            ],
          ),
          const SizedBox(height: AppSpacing.blockGap),
          const SectionTitle('You'),
          const SizedBox(height: 6),
          YouCard(
            name: s.myName ?? 'You',
            subtitle: GroupCopy.meLine(s.myPhone),
            onSignOut: () => _confirmSignOut(context),
            onEdit: s.myPlayerId == null
                ? null
                : () => showEditPlayerSheet(
                    context,
                    title: 'Edit your details',
                    name: s.myName ?? '',
                    phone: s.myPhone,
                    isMe: true,
                    save: (name, phone) => context.read<GroupCubit>().editMe(
                      name: name,
                      phone: phone!,
                    ),
                  ),
          ),
          const SizedBox(height: AppSpacing.blockGap),
          const SectionTitle('About'),
          const SizedBox(height: 6),
          SettingsList(
            children: [
              LinkRow(
                label: 'Terms',
                onTap: () => openLegalPage(context, Env.termsUrl),
              ),
              LinkRow(
                label: 'Privacy Policy',
                onTap: () => openLegalPage(context, Env.privacyUrl),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.blockGap),
          SettingsList(
            children: [
              DangerRow(
                label: 'Delete account',
                onTap: () => showDeleteAccountDialog(
                  context,
                  groupName: s.name,
                  playerCount: s.playerCount,
                ),
              ),
            ],
          ),
        ];
    }
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final session = context.read<SessionCubit>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'Your group and games stay saved. Sign back in with Google any time.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: context.colors.danger),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (ok ?? false) await session.signOut();
  }
}
