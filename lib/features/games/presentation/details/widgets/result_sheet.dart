import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../../app/theme/app_theme.dart';
import '../game_details_cubit.dart';

/// Same limit as the database (results.score_a / score_b are smallint);
/// no pickup game gets near it.
const kMaxGoals = 99;

/// Enter or correct the score (PLAN.md §6). Returns the snackbar text, or
/// null if nothing changed.
Future<String?> showResultSheet(BuildContext context) {
  final cubit = context.read<GameDetailsCubit>();
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (_) =>
        BlocProvider.value(value: cubit, child: const _ResultSheet()),
  );
}

class _ResultSheet extends StatefulWidget {
  const _ResultSheet();

  @override
  State<_ResultSheet> createState() => _ResultSheetState();
}

class _ResultSheetState extends State<_ResultSheet> {
  late final _game = context.read<GameDetailsCubit>().state.game!;
  late int _blue = _game.result?.scoreA ?? 0;
  late int _white = _game.result?.scoreB ?? 0;
  bool _saving = false;
  String? _error;

  static int _step(int value, int by) => (value + by).clamp(0, kMaxGoals);

  Future<void> _run(Future<bool> Function() action, String done) async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final ok = await action();
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(done);
    } else {
      setState(() {
        _saving = false;
        _error = "Couldn't save. Check your connection.";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final cubit = context.read<GameDetailsCubit>();
    final editing = _game.result != null;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                editing ? 'Edit result' : 'Enter result',
                style: text.titleLarge,
              ),
            ),
            Text(
              _game.hasTeams
                  ? 'Updates everyone’s results-based rating.'
                  : 'No teams were saved for this game, so ratings won’t '
                        'change. The score is still recorded.',
              style: text.bodySmall,
            ),
            const SizedBox(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _ScoreStepper(
                    team: 'Blue',
                    value: _blue,
                    enabled: !_saving,
                    onStep: (d) => setState(() => _blue = _step(_blue, d)),
                  ),
                ),
                Padding(
                  // Level with the numbers, below the team labels.
                  padding: const EdgeInsets.only(top: 20),
                  child: Text(
                    '–',
                    style: AppTypography.number(44).copyWith(color: c.inkMuted),
                  ),
                ),
                Expanded(
                  child: _ScoreStepper(
                    team: 'White',
                    value: _white,
                    enabled: !_saving,
                    onStep: (d) => setState(() => _white = _step(_white, d)),
                  ),
                ),
              ],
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
              onPressed: _saving
                  ? null
                  : () => _run(
                      () => cubit.saveResult(blue: _blue, white: _white),
                      'Result saved',
                    ),
              child: _saving
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : const Text('Save result'),
            ),
            if (editing) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: _saving
                    ? null
                    : () => _run(cubit.removeResult, 'Result removed'),
                style: TextButton.styleFrom(foregroundColor: c.danger),
                child: const Text('Remove result'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// "BLUE", a big number, and − / + buttons.
class _ScoreStepper extends StatelessWidget {
  const _ScoreStepper({
    required this.team,
    required this.value,
    required this.enabled,
    required this.onStep,
  });

  final String team;
  final int value;
  final bool enabled;

  /// −1 or +1, applied to the latest value (fast taps never use a stale one).
  final ValueChanged<int> onStep;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = IconButton.styleFrom(
      side: BorderSide(color: c.inputBorder, width: AppSizes.borderThick),
      fixedSize: const Size.square(AppSizes.minTouch),
    );
    return Column(
      children: [
        Text(
          team.toUpperCase(),
          style: AppTypography.sectionLabel.copyWith(color: c.inkMuted),
        ),
        const SizedBox(height: 4),
        Semantics(
          label: '$team goals',
          value: '$value',
          liveRegion: true,
          excludeSemantics: true,
          child: Text(
            '$value',
            style: AppTypography.number(44).copyWith(color: c.ink),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              tooltip: 'One less for $team',
              style: style,
              onPressed: enabled && value > 0 ? () => onStep(-1) : null,
              icon: const Icon(LucideIcons.minus, size: 18),
            ),
            const SizedBox(width: 12),
            IconButton(
              tooltip: 'One more for $team',
              style: style,
              onPressed: enabled && value < kMaxGoals ? () => onStep(1) : null,
              icon: const Icon(LucideIcons.plus, size: 18),
            ),
          ],
        ),
      ],
    );
  }
}
