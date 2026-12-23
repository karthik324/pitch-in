import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/formatting/rupee_input_formatter.dart';
import '../../../../core/widgets/labeled_text_field.dart';
import '../../../games/domain/game.dart';
import '../../../games/domain/new_game.dart';
import '../../../games/presentation/widgets/format_picker.dart';
import '../../domain/group_settings.dart';
import '../group_copy.dart';
import '../group_cubit.dart';

/// The edit sheets behind the Group tab's rows. Each one saves through
/// [GroupCubit] and closes; a failed save shows a message on the page and
/// puts the old value back.

GroupDefaults _current(GroupCubit cubit) =>
    cubit.state.settings?.defaults ?? const GroupDefaults();

GroupDefaults _defaults(BuildContext context) =>
    _current(context.read<GroupCubit>());

GroupDefaults _with(
  GroupDefaults d, {
  String? Function()? turf,
  int? Function()? weekday,
  Kickoff? Function()? kickoff,
  int? Function()? playersPerSide,
  int? Function()? costRupees,
}) => GroupDefaults(
  turf: turf != null ? turf() : d.turf,
  weekday: weekday != null ? weekday() : d.weekday,
  kickoff: kickoff != null ? kickoff() : d.kickoff,
  playersPerSide: playersPerSide != null ? playersPerSide() : d.playersPerSide,
  costRupees: costRupees != null ? costRupees() : d.costRupees,
);

Future<void> _show(BuildContext context, Widget sheet) {
  final cubit = context.read<GroupCubit>();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => BlocProvider.value(value: cubit, child: sheet),
  );
}

Future<void> showRenameSheet(BuildContext context) => _show(
  context,
  _TextSheet(
    title: 'Group name',
    label: 'Name',
    initial: context.read<GroupCubit>().state.settings?.name ?? '',
    maxLength: kMaxGroupNameLength,
    validate: groupNameError,
    onSave: (cubit, v) => cubit.rename(v),
  ),
);

Future<void> showTurfSheet(BuildContext context) => _show(
  context,
  _TextSheet(
    title: 'Usual turf',
    label: 'Turf',
    helper: 'Where you usually book.',
    initial: _defaults(context).turf ?? '',
    maxLength: kMaxTurfLength,
    validate: (v) => v.trim().isEmpty ? 'Enter the turf' : null,
    onSave: (cubit, v) =>
        cubit.saveDefaults(_with(_current(cubit), turf: () => v.trim())),
    onClear: _defaults(context).turf == null
        ? null
        : (cubit) =>
              cubit.saveDefaults(_with(_current(cubit), turf: () => null)),
  ),
);

Future<void> showCostSheet(BuildContext context) {
  final cost = _defaults(context).costRupees;
  return _show(
    context,
    _TextSheet(
      title: 'Booking cost',
      label: 'Total booking cost',
      helper: 'What you usually pay on Playo for the slot.',
      prefixText: '₹',
      initial: cost == null ? '' : RupeeInputFormatter.format(cost),
      keyboardType: TextInputType.number,
      formatters: [RupeeInputFormatter()],
      validate: (v) {
        final n = _rupees(v);
        if (n == null || n == 0) return 'Enter the cost';
        if (n > kMaxCostRupees) return 'That looks too high';
        return null;
      },
      onSave: (cubit, v) => cubit.saveDefaults(
        _with(_current(cubit), costRupees: () => _rupees(v)),
      ),
      onClear: cost == null
          ? null
          : (cubit) => cubit.saveDefaults(
              _with(_current(cubit), costRupees: () => null),
            ),
    ),
  );
}

Future<void> showFormatSheet(BuildContext context) =>
    _show(context, const _FormatSheet());

Future<void> showKickoffSheet(BuildContext context) =>
    _show(context, const _KickoffSheet());

Future<void> showLateDropoutSheet(BuildContext context) =>
    _show(context, const _LateDropoutSheet());

int? _rupees(String text) {
  final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
  return digits.isEmpty ? null : int.parse(digits);
}

/// Title, content, then Clear (when there's a value) and Save.
class _SheetFrame extends StatelessWidget {
  const _SheetFrame({
    required this.title,
    required this.child,
    this.onSave,
    this.onClear,
  });

  final String title;
  final Widget child;
  final VoidCallback? onSave;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(title, style: text.titleLarge),
              ),
              const SizedBox(height: 16),
              child,
              const SizedBox(height: 20),
              Row(
                children: [
                  if (onClear != null) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: onClear,
                        child: const Text('Clear'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.inCard),
                  ],
                  if (onSave != null)
                    Expanded(
                      child: FilledButton(
                        onPressed: onSave,
                        child: const Text('Save'),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TextSheet extends StatefulWidget {
  const _TextSheet({
    required this.title,
    required this.label,
    required this.initial,
    required this.validate,
    required this.onSave,
    this.onClear,
    this.helper,
    this.prefixText,
    this.maxLength,
    this.keyboardType,
    this.formatters,
  });

  final String title;
  final String label;
  final String initial;
  final String? helper;
  final String? prefixText;
  final int? maxLength;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? formatters;
  final String? Function(String) validate;
  final void Function(GroupCubit cubit, String value) onSave;
  final void Function(GroupCubit cubit)? onClear;

  @override
  State<_TextSheet> createState() => _TextSheetState();
}

class _TextSheetState extends State<_TextSheet> {
  late final _controller = TextEditingController(text: widget.initial);
  bool _showError = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    if (widget.validate(_controller.text) != null) {
      setState(() => _showError = true);
      return;
    }
    widget.onSave(context.read<GroupCubit>(), _controller.text);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final onClear = widget.onClear;
    return _SheetFrame(
      title: widget.title,
      onSave: _save,
      onClear: onClear == null
          ? null
          : () {
              onClear(context.read<GroupCubit>());
              Navigator.of(context).pop();
            },
      child: LabeledTextField(
        label: widget.label,
        controller: _controller,
        helper: widget.helper,
        prefixText: widget.prefixText,
        error: _showError ? widget.validate(_controller.text) : null,
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => _save(),
        keyboardType: widget.keyboardType,
        textCapitalization: widget.keyboardType == null
            ? TextCapitalization.words
            : TextCapitalization.none,
        textInputAction: TextInputAction.done,
        inputFormatters: [
          if (widget.maxLength != null)
            LengthLimitingTextInputFormatter(widget.maxLength),
          ...?widget.formatters,
        ],
      ),
    );
  }
}

/// Tapping a format saves it straight away.
class _FormatSheet extends StatelessWidget {
  const _FormatSheet();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<GroupCubit>();
    final d = _defaults(context);
    void save(int? n) {
      cubit.saveDefaults(_with(d, playersPerSide: () => n));
      Navigator.of(context).pop();
    }

    return _SheetFrame(
      title: 'Format',
      onClear: d.playersPerSide == null ? null : () => save(null),
      child: FormatPicker(selected: d.playersPerSide ?? -1, onChanged: save),
    );
  }
}

class _LateDropoutSheet extends StatelessWidget {
  const _LateDropoutSheet();

  static const _perRow = 3;
  static const _gap = 8.0;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<GroupCubit>();
    final current =
        cubit.state.settings?.lateDropoutHours ?? kDefaultLateDropoutHours;
    final text = Theme.of(context).textTheme;
    void save(int hours) {
      cubit.setLateDropout(hours);
      Navigator.of(context).pop();
    }

    return _SheetFrame(
      title: 'Late dropout after',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Dropping out this close to kickoff is flagged as late. It '
            'doesn’t change who pays. Past dropouts keep their flag.',
            style: text.bodySmall,
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final w = (constraints.maxWidth - _gap * (_perRow - 1)) / _perRow;
              return Wrap(
                spacing: _gap,
                runSpacing: _gap,
                children: [
                  for (final h in kLateDropoutChoices)
                    SizedBox(
                      width: w,
                      child: _ChoiceTile(
                        label: h == 0 ? 'Off' : '$h h',
                        semanticsLabel: h == 0
                            ? 'Off'
                            : '$h hours before kickoff',
                        selected: h == current,
                        onTap: () => save(h),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// One option tile (same look as the format picker).
class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.label,
    required this.semanticsLabel,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String semanticsLabel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(AppRadius.input);
    return Semantics(
      button: true,
      selected: selected,
      label: semanticsLabel,
      excludeSemantics: true,
      child: Material(
        color: selected ? c.brand : c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? c.brand : c.inputBorder,
            width: AppSizes.borderThick,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: SizedBox(
            height: 52,
            child: Center(
              child: Text(
                label,
                style: text.titleMedium!.copyWith(
                  fontWeight: FontWeight.w700,
                  color: selected ? c.onBrand : c.ink,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _KickoffSheet extends StatefulWidget {
  const _KickoffSheet();

  @override
  State<_KickoffSheet> createState() => _KickoffSheetState();
}

class _KickoffSheetState extends State<_KickoffSheet> {
  late final GroupDefaults _start = _defaults(context);
  late int? _day = _start.weekday;
  late Kickoff? _time = _start.kickoff;
  late final _timeText = TextEditingController(
    text: _time == null ? '' : GroupCopy.time(_time!),
  );

  @override
  void dispose() {
    _timeText.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final t = _time;
    final picked = await showTimePicker(
      context: context,
      initialTime: t == null
          ? const TimeOfDay(hour: 7, minute: 0)
          : TimeOfDay(hour: t.hour, minute: t.minute),
      helpText: 'Kickoff',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _time = Kickoff(picked.hour, picked.minute);
      _timeText.text = GroupCopy.time(_time!);
    });
  }

  void _save({bool clear = false}) {
    context.read<GroupCubit>().saveDefaults(
      _with(
        _defaults(context),
        weekday: () => clear ? null : _day,
        kickoff: () => clear ? null : _time,
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final hasValue = _start.weekday != null || _start.kickoff != null;
    return _SheetFrame(
      title: 'Kickoff',
      onSave: _day == null && _time == null ? null : _save,
      onClear: hasValue ? () => _save(clear: true) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Day', style: text.labelMedium),
          const SizedBox(height: 8),
          _WeekdayPicker(
            selected: _day,
            onPicked: (d) => setState(() => _day = _day == d ? null : d),
          ),
          const SizedBox(height: AppSpacing.blockGap),
          LabeledTextField(
            label: 'Time',
            controller: _timeText,
            hint: 'Pick a time',
            readOnly: true,
            onTap: _pickTime,
          ),
        ],
      ),
    );
  }
}

/// Mon … Sun, one tap to pick, tap again to unpick.
class _WeekdayPicker extends StatelessWidget {
  const _WeekdayPicker({required this.selected, required this.onPicked});

  final int? selected;
  final ValueChanged<int> onPicked;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(AppRadius.input);
    return Row(
      children: [
        for (var day = DateTime.monday; day <= DateTime.sunday; day++) ...[
          if (day > DateTime.monday) const SizedBox(width: 6),
          Expanded(
            child: Semantics(
              button: true,
              selected: day == selected,
              child: Material(
                color: day == selected ? c.brand : c.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: radius,
                  side: BorderSide(
                    color: day == selected ? c.brand : c.inputBorder,
                    width: AppSizes.borderThick,
                  ),
                ),
                child: InkWell(
                  borderRadius: radius,
                  onTap: () => onPicked(day),
                  child: SizedBox(
                    height: AppSizes.input,
                    child: Center(
                      child: Text(
                        GroupCopy.weekday(day),
                        style: text.labelMedium!.copyWith(
                          color: day == selected ? c.onBrand : c.ink,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
