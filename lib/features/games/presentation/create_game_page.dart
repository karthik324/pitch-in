import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/formatting/rupee_input_formatter.dart';
import '../../../core/widgets/labeled_text_field.dart';
import '../domain/new_game.dart';
import 'create/create_game_cubit.dart';
import 'widgets/format_picker.dart';
import 'widgets/share_summary_card.dart';

/// New game. Design: docs/design/screens/Create.dc.html
class CreateGamePage extends StatelessWidget {
  const CreateGamePage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return BlocConsumer<CreateGameCubit, CreateGameState>(
      listenWhen: (a, b) =>
          a.status != b.status || (b.failure != null && a.failure != b.failure),
      listener: (context, state) {
        final messenger = ScaffoldMessenger.of(context);
        if (state.status == CreateGameStatus.created) {
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  state.announcementCopied
                      ? 'Game created. Announcement copied, paste it in your '
                            'WhatsApp group.'
                      : "Game created. The join link isn't set up yet "
                            '(JOIN_BASE_URL).',
                ),
              ),
            );
          // PopScope has to rebuild with canPop: true first.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) context.pop();
          });
        } else if (state.failure != null) {
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(state.failure!.message)));
        }
      },
      builder: (context, state) {
        final canLeave =
            !state.isDirty || state.status == CreateGameStatus.created;
        return PopScope(
          canPop: canLeave,
          onPopInvokedWithResult: (didPop, _) async {
            if (didPop || state.submitting) return;
            if (await _confirmDiscard(context) && context.mounted) {
              context.pop();
            }
          },
          child: Scaffold(
            appBar: AppBar(
              backgroundColor: c.surface,
              titleSpacing: 0,
              leadingWidth: AppSpacing.screen + AppSizes.minTouch + 4,
              leading: Padding(
                padding: const EdgeInsets.only(left: 12),
                child: IconButton(
                  tooltip: 'Cancel and go back',
                  icon: const Icon(LucideIcons.x, size: 22),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ),
              title: Text(
                'New game',
                style: AppTypography.number(20).copyWith(color: c.ink),
              ),
              shape: Border(bottom: BorderSide(color: c.border)),
            ),
            body: switch (state.status) {
              CreateGameStatus.loading => const Center(
                child: CircularProgressIndicator(semanticsLabel: 'Loading'),
              ),
              CreateGameStatus.loadFailed => _LoadError(
                onRetry: context.read<CreateGameCubit>().load,
              ),
              _ => const _CreateGameForm(),
            },
          ),
        );
      },
    );
  }

  Future<bool> _confirmDiscard(BuildContext context) async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard this game?'),
        content: const Text("What you've entered won't be saved."),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep editing'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: context.colors.danger),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    return discard ?? false;
  }
}

/// Built once pre-fill has loaded, so the text fields start with it.
class _CreateGameForm extends StatefulWidget {
  const _CreateGameForm();

  @override
  State<_CreateGameForm> createState() => _CreateGameFormState();
}

class _CreateGameFormState extends State<_CreateGameForm> {
  late final CreateGameCubit _cubit = context.read<CreateGameCubit>();
  late final _turf = TextEditingController(text: _cubit.state.form.turf);
  late final _cost = TextEditingController(
    text: _cubit.state.form.costRupees == null
        ? ''
        : RupeeInputFormatter.format(_cubit.state.form.costRupees!),
  );
  final _date = TextEditingController();
  final _time = TextEditingController();
  final _costFocus = FocusNode();

  static final _dateFormat = DateFormat('EEE, d MMM');
  static final _timeFormat = DateFormat('h:mm a');

  @override
  void dispose() {
    _turf.dispose();
    _cost.dispose();
    _date.dispose();
    _time.dispose();
    _costFocus.dispose();
    super.dispose();
  }

  Future<void> _pickDate(NewGameForm form) async {
    FocusScope.of(context).unfocus();
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: form.date != null && !form.date!.isBefore(today)
          ? form.date!
          : today,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
      helpText: 'Game date',
    );
    if (picked != null) _cubit.dateChanged(picked);
  }

  Future<void> _pickTime(NewGameForm form) async {
    FocusScope.of(context).unfocus();
    final t = form.time;
    final picked = await showTimePicker(
      context: context,
      initialTime: t == null
          ? const TimeOfDay(hour: 7, minute: 0)
          : TimeOfDay(hour: t.hour, minute: t.minute),
      helpText: 'Kickoff',
    );
    if (picked != null) _cubit.timeChanged(Kickoff(picked.hour, picked.minute));
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    _cubit.submit();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return BlocBuilder<CreateGameCubit, CreateGameState>(
      builder: (context, state) {
        final form = state.form;
        final busy = state.submitting;
        final errors = state.showErrors;
        final kickoffError = errors ? form.kickoffError(DateTime.now()) : null;

        _date.text = form.date == null ? '' : _dateFormat.format(form.date!);
        final t = form.time;
        _time.text = t == null
            ? ''
            : _timeFormat.format(DateTime(2000, 1, 1, t.hour, t.minute));

        return Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  18,
                  AppSpacing.screen,
                  18,
                ),
                children: [
                  LabeledTextField(
                    label: 'Turf',
                    hint: 'Where are you playing?',
                    controller: _turf,
                    enabled: !busy,
                    onChanged: _cubit.turfChanged,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.done,
                    error: errors ? form.turfError : null,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: LabeledTextField(
                          label: 'Date',
                          hint: 'Pick a date',
                          controller: _date,
                          readOnly: true,
                          enabled: !busy,
                          onTap: () => _pickDate(form),
                          error: errors ? form.dateError : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: LabeledTextField(
                          label: 'Kickoff',
                          hint: 'Pick a time',
                          controller: _time,
                          readOnly: true,
                          enabled: !busy,
                          onTap: () => _pickTime(form),
                          error: errors ? form.timeError : null,
                        ),
                      ),
                    ],
                  ),
                  if (kickoffError != null) ...[
                    const SizedBox(height: 6),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        kickoffError,
                        style: text.bodySmall!.copyWith(color: c.danger),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Semantics(
                    header: true,
                    child: Text('Format', style: text.labelMedium),
                  ),
                  const SizedBox(height: 8),
                  FormatPicker(
                    selected: form.playersPerSide,
                    enabled: !busy,
                    onChanged: _cubit.formatChanged,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Slots are always even. Extra joiners go on the backup '
                    'list.',
                    style: text.bodySmall,
                  ),
                  const SizedBox(height: 16),
                  LabeledTextField(
                    label: 'Total booking cost',
                    prefixText: '₹',
                    helper: 'What you paid on Playo for the slot.',
                    controller: _cost,
                    focusNode: _costFocus,
                    enabled: !busy,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    inputFormatters: [RupeeInputFormatter()],
                    onChanged: _cubit.costChanged,
                    onSubmitted: (_) => _submit(),
                    error: errors ? form.costError : null,
                  ),
                  const SizedBox(height: 16),
                  ShareSummaryCard(
                    costRupees: form.costRupees,
                    slots: form.slots,
                    shareRupees: form.share,
                  ),
                ],
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: c.surface,
                border: Border(top: BorderSide(color: c.border)),
              ),
              padding: EdgeInsets.fromLTRB(
                AppSpacing.screen,
                12,
                AppSpacing.screen,
                keyboardOpen ? 12 : 28 + MediaQuery.paddingOf(context).bottom,
              ),
              child: SizedBox(
                width: double.infinity,
                height: AppSizes.buttonLg,
                child: FilledButton.icon(
                  onPressed: busy ? null : _submit,
                  icon: busy
                      ? SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: c.brand,
                            semanticsLabel: 'Creating game',
                          ),
                        )
                      : const Icon(LucideIcons.copy, size: 18),
                  label: Text(busy ? 'Creating…' : 'Create & copy join link'),
                  style: FilledButton.styleFrom(
                    textStyle: text.labelLarge!.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: AppSpacing.screenPadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Couldn't load your group. Check your connection.",
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(LucideIcons.refreshCw, size: 18),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
