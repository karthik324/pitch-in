import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/formatting/formatters.dart';
import '../../../../core/phone/phone_number.dart';
import '../../../../core/sharing/link_launcher.dart';
import '../../../../core/widgets/labeled_text_field.dart';
import '../../../../core/widgets/position_picker.dart';
import '../../../games/domain/game.dart';
import '../../domain/player_stats.dart';
import '../../domain/players_repository.dart';
import '../../domain/results_ratings.dart';
import '../players_cubit.dart';
import 'edit_player_sheet.dart';
import 'player_fields.dart';
import 'player_row.dart';
import 'remove_player_dialog.dart';
import 'rating_picker.dart';

/// Tapping a player: rating, position, phone. Every change saves at once;
/// the pencil edits name and phone.
Future<void> showPlayerSheet(BuildContext context, String playerId) async {
  final cubit = context.read<PlayersCubit>();
  final launcher = context.read<LinkLauncher>();
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => BlocProvider.value(
      value: cubit,
      child: _PlayerSheet(playerId: playerId, launcher: launcher),
    ),
  );
  // Re-sort once the sheet is closed, so rows don't jump while rating.
  cubit.resort();
}

class _PlayerSheet extends StatelessWidget {
  const _PlayerSheet({required this.playerId, required this.launcher});

  final String playerId;
  final LinkLauncher launcher;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final cubit = context.read<PlayersCubit>();
    final p = context.select((PlayersCubit c) => c.state.player(playerId));
    final elo = context.select((PlayersCubit c) => c.state.elo[playerId]);
    final stats = context.select(
      (PlayersCubit c) => c.state.stats[playerId] ?? const PlayerStats(),
    );
    if (p == null) return const SizedBox.shrink();

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.name, style: text.titleLarge),
                      Text(PlayerRow.subtitle(p), style: text.bodySmall),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Edit name and phone',
                  onPressed: () => showEditPlayerSheet(
                    context,
                    title: p.isOrganizer ? 'Edit your details' : 'Edit player',
                    name: p.name,
                    phone: p.phone,
                    isMe: p.isOrganizer,
                    save: (name, phone) =>
                        cubit.edit(p.id, name: name, phone: phone),
                  ),
                  style: IconButton.styleFrom(
                    fixedSize: const Size.square(AppSizes.minTouch),
                  ),
                  icon: const Icon(LucideIcons.pencil, size: 18),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text('Skill rating', style: text.labelMedium),
                  ),
                ),
                Icon(LucideIcons.lock, size: 14, color: c.inkMuted),
                const SizedBox(width: 4),
                Text('Only you see this', style: text.bodySmall),
              ],
            ),
            const SizedBox(height: 8),
            RatingPicker(
              value: p.rating,
              onChanged: (n) => cubit.rate(p.id, n),
            ),
            if (p.rating != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => cubit.rate(p.id, null),
                  child: const Text('Clear rating'),
                ),
              )
            else
              const SizedBox(height: AppSpacing.blockGap),
            if (elo != null) ...[
              ResultsRatingNote(elo: elo),
              const SizedBox(height: AppSpacing.blockGap),
            ],
            PlayerStatsSection(stats: stats),
            const SizedBox(height: AppSpacing.blockGapLg),
            PositionPicker(
              selected: p.position,
              onPicked: (pos) => cubit.setPosition(p.id, pos),
              label: 'Position',
            ),
            const SizedBox(height: 6),
            Text(
              'Their default when they join. Each game keeps the position '
              'picked when joining.',
              style: text.bodySmall,
            ),
            if (p.phone != null) ...[
              const SizedBox(height: 20),
              Row(
                children: [
                  Icon(LucideIcons.phone, size: 18, color: c.inkMuted),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      PhoneNumber.display(p.phone!),
                      style: text.bodyLarge,
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => launcher.openWhatsApp(phone: p.phone!),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, AppSizes.minTouch),
                    ),
                    icon: const Icon(LucideIcons.messageCircle, size: 18),
                    label: const Text('WhatsApp'),
                  ),
                ],
              ),
            ],
            if (!p.isOrganizer) ...[
              const SizedBox(height: AppSpacing.blockGapLg),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => confirmRemovePlayer(
                    context,
                    p,
                    closeSheet: () => Navigator.of(context).pop(),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: c.danger,
                    minimumSize: const Size(0, AppSizes.minTouch),
                  ),
                  icon: const Icon(LucideIcons.userMinus, size: 18),
                  label: const Text('Remove from group'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// "Add": someone the organizer found who didn't use the join link.
Future<void> showAddPlayerSheet(BuildContext context) {
  final cubit = context.read<PlayersCubit>();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) =>
        BlocProvider.value(value: cubit, child: const _AddPlayerSheet()),
  );
}

class _AddPlayerSheet extends StatefulWidget {
  const _AddPlayerSheet();

  @override
  State<_AddPlayerSheet> createState() => _AddPlayerSheetState();
}

class _AddPlayerSheetState extends State<_AddPlayerSheet> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  Position? _position;
  int? _rating;
  bool _showErrors = false;
  bool _saving = false;
  String? _phoneTaken;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  String? get _nameError => PlayerFields.nameError(_name.text);

  String? get _phoneError =>
      _phoneTaken ?? PlayerFields.phoneError(_phone.text);

  Future<void> _submit() async {
    if (_saving) return;
    setState(() {
      _showErrors = true;
      _error = null;
    });
    if (_nameError != null || _phoneError != null) return;
    setState(() => _saving = true);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final name = _name.text.trim();
    try {
      final added = await context.read<PlayersCubit>().add(
        name: name,
        phone: PhoneNumber.parse(_phone.text),
        position: _position,
        rating: _rating,
      );
      navigator.pop();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              added != null && added.restored
                  ? '${added.player.name} is back, with their past games'
                  : '$name added',
            ),
          ),
        );
    } on PlayersFailure catch (f) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        switch (f.kind) {
          case PlayersFailureKind.duplicatePhone:
            _phoneTaken = PlayerFields.phoneTaken;
          case PlayersFailureKind.network:
            _error = "Couldn't add them. Check your connection.";
          case PlayersFailureKind.unknown:
            _error = "Couldn't add them. Try again.";
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Add a player', style: text.titleLarge),
              Text(
                "For someone who won't use the join link.",
                style: text.bodySmall,
              ),
              const SizedBox(height: 16),
              LabeledTextField(
                label: 'Name',
                controller: _name,
                error: _showErrors ? _nameError : null,
                onChanged: (_) => setState(() {}),
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                inputFormatters: PlayerFields.nameFormatters,
              ),
              const SizedBox(height: AppSpacing.blockGap),
              LabeledTextField(
                label: 'Phone number',
                controller: _phone,
                hint: PlayerFields.phoneHint,
                helper: 'Optional. Links them when they use the join link.',
                error: _showErrors ? _phoneError : null,
                onChanged: (_) => setState(() => _phoneTaken = null),
                keyboardType: TextInputType.phone,
                inputFormatters: PlayerFields.phoneFormatters,
              ),
              const SizedBox(height: AppSpacing.blockGap),
              PositionPicker(
                selected: _position,
                onPicked: (p) => setState(() => _position = p),
                label: 'Position',
              ),
              const SizedBox(height: AppSpacing.blockGap),
              Text('Skill rating (optional)', style: text.labelMedium),
              const SizedBox(height: 8),
              RatingPicker(
                value: _rating,
                onChanged: (n) =>
                    setState(() => _rating = _rating == n ? null : n),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _error!,
                    style: text.bodySmall!.copyWith(color: c.danger),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _saving ? null : _submit,
                child: _saving
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : const Text('Add player'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "From results: 7.6 · ▲0.4 last game" (PLAN.md §6).
class ResultsRatingNote extends StatelessWidget {
  const ResultsRatingNote({super.key, required this.elo});

  final EloRating elo;

  static String line(EloRating e) {
    final change = e.lastSkillChange;
    final arrow = change >= 0 ? '▲' : '▼';
    return 'From results: ${e.skill.toStringAsFixed(1)} · '
        '$arrow${change.abs().toStringAsFixed(1)} last game';
  }

  static String note(EloRating e) {
    final games = '${e.games} ${e.games == 1 ? 'game' : 'games'}';
    return e.established
        ? '$games. Teams use this instead of your rating.'
        : '$games. Teams use it after $kEloMinGames; until then, your rating.';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: c.tint,
        borderRadius: BorderRadius.circular(AppRadius.input),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.trendingUp, size: 18, color: c.brand),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(line(elo), style: text.titleSmall),
                const SizedBox(height: 2),
                Text(note(elo), style: text.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Played, W · D · L, win rate and streak, then "Last played …".
class PlayerStatsSection extends StatelessWidget {
  const PlayerStatsSection({super.key, required this.stats});

  final PlayerStats stats;

  static String record(PlayerStats s) => '${s.wins} · ${s.draws} · ${s.losses}';

  static String winRate(PlayerStats s) => switch (s.winRate) {
    final r? => '${(r * 100).round()}%',
    null => '–',
  };

  static String footnote(PlayerStats s) {
    final last = s.lastPlayed;
    if (last == null) return 'Hasn’t played yet.';
    final when = 'Last played ${formatShortDate(last.toLocal())}.';
    return s.winRate == null
        ? '$when Win rate after $kMinGamesForWinRate scored games.'
        : when;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text('Stats', style: text.labelMedium)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: Border.all(color: c.border),
            borderRadius: BorderRadius.circular(AppRadius.input),
          ),
          child: Row(
            children: [
              _StatTile(
                value: '${stats.played}',
                label: 'Played',
                semantics: '${stats.played} played',
              ),
              _StatTile(
                value: record(stats),
                label: 'W · D · L',
                semantics:
                    '${stats.wins} won, ${stats.draws} drawn, '
                    '${stats.losses} lost',
              ),
              _StatTile(
                value: winRate(stats),
                label: 'Win rate',
                semantics: stats.winRate == null
                    ? 'Win rate not shown yet'
                    : 'Win rate ${winRate(stats)}',
              ),
              _StatTile(
                value: '${stats.streak}',
                label: 'In a row',
                semantics: '${stats.streak} in a row',
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(footnote(stats), style: text.bodySmall),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.value,
    required this.label,
    required this.semantics,
  });

  final String value;
  final String label;
  final String semantics;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: Semantics(
        label: semantics,
        excludeSemantics: true,
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: AppTypography.number(22).copyWith(color: c.ink),
              ),
            ),
            const SizedBox(height: 2),
            Text(label, style: text.bodySmall, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
